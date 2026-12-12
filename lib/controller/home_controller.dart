import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/core/services/location_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:delivery/core/functions/handling_data_controller.dart';
import 'package:delivery/data/datasource/remote/home_data.dart';
import 'package:delivery/data/datasource/remote/auth/login_data.dart';
import 'package:delivery/data/datasource/remote/linkapi.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:delivery/data/datasource/remote/order_data.dart';
import '../../../core/class/status_request.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/functions/custom_snackbar.dart';
import 'package:flutter_tts/flutter_tts.dart';

class HomeController extends GetxController {
  StatusRequest statusRequest = StatusRequest.none;
  bool isAvailable = true;
  bool hasInternet = true;
  StreamSubscription? _connectivitySubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;
  bool _isDrawingRoute = false;
  LatLng? _lastRoutedStart;
  LatLng? _lastRoutedEnd;
  final FlutterTts _navigationTts = FlutterTts();
  Future<bool>? _navigationVoiceSetup;
  final List<_NavigationStep> _navigationSteps = [];
  final Set<String> _announcedManeuvers = {};
  int _nextNavigationStepIndex = 0;
  int _navigationSession = 0;
  double _currentHeading = 0;
  bool isDrivingModeActive = false;
  String navigationInstruction = '';
  double? navigationDistanceMeters;

  List ordersList = [];
  List myTripsList = [];
  List nearbyTripsList = [];
  final Set<String> processingDeliveryOffers = {};
  final Set<String> processingTripOffers = {};

  int selectedTab = 0;

  Map driverData = {};

  late HomeData homeData;
  late LoginData loginData;

  GoogleMapController? mapController;
  final LatLng kInitialCenter = const LatLng(27.2579, 33.8116);
  final double kInitialZoom = 13.0;

  LatLng myCurrentLocation = const LatLng(27.2579, 33.8116);

  LatLng? currentSelectedCustomerLocation;

  StreamSubscription<Position>? positionStream;

  Set<Marker> markers = {};
  Set<Polyline> polylines = {};

  Timer? _refreshTimer;
  Future<void>? _driverOrdersRefresh;
  bool _driverOrdersRefreshQueued = false;
  IO.Socket? _realtimeSocket;

  @override
  void onInit() {
    homeData = HomeData(Get.find());
    loginData = LoginData(Get.find());
    getDriverProfile();
    getDriverOrders();
    startLiveLocationTracking();
    _checkInitialInternet();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      _updateConnectionStatus,
    );
    if (LocalStorage.isLoggedIn()) {
      _connectRealtimeUpdates();
    }
    _messageSubscription = FirebaseMessaging.onMessage.listen((message) {
      if (message.data['type'] == 'order' || message.data['type'] == 'trip') {
        unawaited(getDriverOrders(isSilent: true));
      }
    });
    if (LocalStorage.isLoggedIn()) {
      if (LocalStorage.getNotifications()) {
        unawaited(_syncFcmToken());
      }
      _tokenRefreshSubscription = FirebaseMessaging.instance.onTokenRefresh
          .listen(
            (token) => unawaited(_syncFcmToken(token)),
            onError: (Object error) {
              debugPrint('FCM token refresh stream failed: $error');
            },
          );
    }
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      getDriverOrders(isSilent: true);
    });
    super.onInit();
  }

  void _connectRealtimeUpdates() {
    final token = LocalStorage.getToken();
    if (token == null || token.isEmpty) return;

    final socket = IO.io(
      Uri.parse(AppLink.server).origin,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableReconnection()
          .disableAutoConnect()
          .build(),
    );
    _realtimeSocket = socket;

    const refreshEvents = [
      'new_delivery_offer',
      'delivery_offer_accepted',
      'delivery_offer_expired',
      'order_assigned',
      'order_group_updated',
      'order-status-updated',
      'order_updated',
      'new_trip',
      'trip_updated',
    ];
    for (final event in refreshEvents) {
      socket.on(event, (_) => unawaited(getDriverOrders(isSilent: true)));
    }

    socket.onConnect((_) {
      debugPrint('Realtime order and trip updates connected.');
      unawaited(getDriverOrders(isSilent: true));
    });
    socket.onConnectError((error) {
      debugPrint('Realtime connection failed: $error');
    });
    socket.onError((error) {
      debugPrint('Realtime socket error: $error');
    });
    socket.connect();
  }

  Future<void> _syncFcmToken([String? refreshedToken]) async {
    if (!LocalStorage.isLoggedIn() || !LocalStorage.getNotifications()) return;

    final deliveryId = LocalStorage.getUserId();
    if (deliveryId == null) return;

    try {
      final token =
          refreshedToken ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) {
        debugPrint(
          'FCM token unavailable; delivery notifications cannot be registered.',
        );
        return;
      }

      final result = await loginData.patchData(deliveryId, token);
      if (result is StatusRequest) {
        if (result != StatusRequest.success) {
          debugPrint('FCM token registration failed: $result');
        }
      } else if (result is! Map || result['success'] != true) {
        debugPrint('FCM token registration returned an unsuccessful response.');
      }
    } on FirebaseException catch (error) {
      debugPrint(
        'FCM token registration failed (${error.code}): ${error.message}',
      );
    } on PlatformException catch (error) {
      debugPrint(
        'FCM token registration failed (${error.code}): ${error.message}',
      );
    }
  }

  Future<void> _checkInitialInternet() async {
    var result = await Connectivity().checkConnectivity();
    _updateConnectionStatus(result);
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    bool hasConnection = results.any(
      (result) =>
          result == ConnectivityResult.mobile ||
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.ethernet,
    );
    if (hasInternet != hasConnection) {
      hasInternet = hasConnection;
      update();
    }
  }

  Future<bool> _showProminentDisclosure() async {
    bool accepted = false;
    await Get.defaultDialog(
      title: "Location Access",
      titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      content: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.0),
        child: Text(
          "Halal Rider uses your precise location to provide and operate delivery services. "
          "Your location may be collected while the app is running in the background so that "
          "your delivery location can be updated and shared with the delivery platform when you "
          "are actively working on deliveries.\n\n"
          "We use your location only to provide and support delivery-related services.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14),
        ),
      ),
      barrierDismissible: false,
      confirm: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: Color(0xFF002AFF)),
        onPressed: () {
          accepted = true;
          Get.back();
        },
        child: const Text("Continue", style: TextStyle(color: Colors.white)),
      ),
      cancel: TextButton(
        onPressed: () {
          accepted = false;
          Get.back();
        },
        child: const Text("Decline", style: TextStyle(color: Colors.grey)),
      ),
    );
    return accepted;
  }

  Future<void> startLiveLocationTracking() async {
    // Start continuous tracking service (keeps updating backend as long as the app is open)
    await LocationService.instance.startTracking();

    if (LocationService.instance.currentPosition != null) {
      final pos = LocationService.instance.currentPosition!;
      myCurrentLocation = LatLng(pos.latitude, pos.longitude);
      _currentHeading = pos.heading;
      updateDriverMarkerOnMap();
      update();
    }

    LocationService.instance.onLocationChanged = (Position position) {
      myCurrentLocation = LatLng(position.latitude, position.longitude);
      _currentHeading = position.heading;
      updateDriverMarkerOnMap();
      _followDriverCamera();
      _updateNavigationProgress(myCurrentLocation);
      if (currentSelectedCustomerLocation != null) {
        drawRoute();
      }
      for (var trip in myTripsList) {
        if (trip["status"] == "in_progress") {
          homeData.trackingTrip(
            trip["id"].toString(),
            position.latitude,
            position.longitude,
          );
        }
      }
      update();
    };
  }

  void animateAndSelectCustomer(double customerLat, double customerLng) {
    currentSelectedCustomerLocation = LatLng(customerLat, customerLng);
    mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(currentSelectedCustomerLocation!, 15.5),
    );
    drawRoute(force: true);
  }

  void navigateToTargetOnHomeMap(double targetLat, double targetLng) {
    currentSelectedCustomerLocation = LatLng(targetLat, targetLng);
    if (mapController != null) {
      mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(currentSelectedCustomerLocation!, 15.5),
      );
    }
    drawRoute(force: true);
    update();
  }

  void goToMyLocation() {
    if (isDrivingModeActive) {
      _followDriverCamera();
    } else {
      mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(myCurrentLocation, 15.5),
      );
    }
  }

  void startInAppNavigation(double targetLat, double targetLng) {
    _navigationSession++;
    isDrivingModeActive = true;
    currentSelectedCustomerLocation = LatLng(targetLat, targetLng);
    _navigationSteps.clear();
    _announcedManeuvers.clear();
    _nextNavigationStepIndex = 0;
    navigationInstruction = 'navigation_route_calculating'.tr;
    navigationDistanceMeters = null;
    _followDriverCamera();
    drawRoute(force: true);
    unawaited(_initializeNavigationVoice());
    update();
  }

  void stopInAppNavigation() {
    _navigationSession++;
    isDrivingModeActive = false;
    navigationDistanceMeters = null;
    unawaited(_navigationTts.stop());
    update();
  }

  void _followDriverCamera() {
    final controller = mapController;
    if (!isDrivingModeActive || controller == null) return;

    unawaited(
      controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: myCurrentLocation,
            zoom: 18,
            tilt: 55,
            bearing: _currentHeading.clamp(0, 360).toDouble(),
          ),
        ),
      ),
    );
  }

  Future<bool> _initializeNavigationVoice() {
    return _navigationVoiceSetup ??= _configureNavigationVoice();
  }

  Future<bool> _configureNavigationVoice() async {
    final language = Get.locale?.languageCode == 'ar' ? 'ar-EG' : 'en-US';
    try {
      if (await _navigationTts.isLanguageAvailable(language) != true) {
        CustomSnackBar.error('Error'.tr, 'navigation_voice_unavailable'.tr);
        return false;
      }

      await _navigationTts.setLanguage(language);
      await _navigationTts.setSpeechRate(0.48);
      await _navigationTts.setVolume(1);
      await _navigationTts.awaitSpeakCompletion(true);
      return true;
    } on PlatformException catch (error) {
      debugPrint('Navigation voice setup failed: ${error.message}');
      CustomSnackBar.error('Error'.tr, 'navigation_voice_unavailable'.tr);
      return false;
    }
  }

  Future<void> _speakNavigationInstruction(String text, int session) async {
    if (await _initializeNavigationVoice() != true ||
        session != _navigationSession) {
      return;
    }

    try {
      await _navigationTts.speak(text);
    } on PlatformException catch (error) {
      debugPrint('Navigation voice playback failed: ${error.message}');
      CustomSnackBar.error('Error'.tr, 'navigation_voice_unavailable'.tr);
    }
  }

  List<_NavigationStep> _parseNavigationSteps(List<dynamic> rawSteps) {
    final steps = <_NavigationStep>[];
    for (final rawStep in rawSteps) {
      if (rawStep is! Map || rawStep['maneuver'] is! Map) continue;

      final maneuver = rawStep['maneuver'] as Map;
      final location = maneuver['location'];
      if (location is! List || location.length < 2) continue;
      if (location[0] is! num || location[1] is! num) continue;

      final type = maneuver['type']?.toString() ?? 'continue';
      final modifier = maneuver['modifier']?.toString() ?? '';
      final roadName = rawStep['name']?.toString().trim() ?? '';
      final action = _navigationAction(type, modifier);
      final instruction = roadName.isEmpty || type == 'arrive'
          ? action
          : '$action ${"navigation_onto".tr} $roadName';

      steps.add(
        _NavigationStep(
          key: '${location[1]},${location[0]}:$type:$modifier',
          latitude: (location[1] as num).toDouble(),
          longitude: (location[0] as num).toDouble(),
          type: type,
          instruction: instruction,
        ),
      );
    }
    return steps;
  }

  String _navigationAction(String type, String modifier) {
    if (type == 'arrive') return 'navigation_arrive'.tr;
    if (type == 'depart') return 'navigation_depart'.tr;
    if (type == 'turn' || type == 'end of road' || type == 'roundabout turn') {
      switch (modifier) {
        case 'left':
          return 'navigation_turn_left'.tr;
        case 'right':
          return 'navigation_turn_right'.tr;
        case 'slight left':
          return 'navigation_turn_slight_left'.tr;
        case 'slight right':
          return 'navigation_turn_slight_right'.tr;
        case 'sharp left':
          return 'navigation_turn_sharp_left'.tr;
        case 'sharp right':
          return 'navigation_turn_sharp_right'.tr;
        case 'uturn':
        case 'U-turn':
          return 'navigation_turn_around'.tr;
        default:
          return 'navigation_continue'.tr;
      }
    }
    if (type == 'roundabout' || type == 'rotary' || type == 'exit roundabout') {
      return 'navigation_roundabout'.tr;
    }
    if (type == 'merge') return 'navigation_merge'.tr;
    if (type == 'fork') {
      if (modifier.contains('left')) return 'navigation_keep_left'.tr;
      if (modifier.contains('right')) return 'navigation_keep_right'.tr;
      return 'navigation_continue'.tr;
    }
    if (type == 'on ramp') return 'navigation_on_ramp'.tr;
    if (type == 'off ramp') return 'navigation_off_ramp'.tr;
    return 'navigation_continue'.tr;
  }

  void _replaceNavigationSteps(List<_NavigationStep> steps) {
    final previousStep = _nextNavigationStepIndex < _navigationSteps.length
        ? _navigationSteps[_nextNavigationStepIndex]
        : null;
    var nextIndex = -1;
    if (previousStep != null) {
      nextIndex = steps.indexWhere((step) => step.key == previousStep.key);
    }

    _navigationSteps
      ..clear()
      ..addAll(steps);

    if (_navigationSteps.isEmpty) {
      _nextNavigationStepIndex = 0;
      if (isDrivingModeActive) {
        navigationInstruction = 'navigation_route_unavailable'.tr;
        navigationDistanceMeters = null;
      }
      update();
      return;
    }

    if (nextIndex < 0 || nextIndex >= _navigationSteps.length) {
      nextIndex = _navigationSteps.indexWhere((step) => step.type != 'depart');
      if (nextIndex < 0) nextIndex = 0;
    }
    _nextNavigationStepIndex = nextIndex;
    _updateNavigationProgress(myCurrentLocation);
    update();
  }

  void _updateNavigationProgress(LatLng location) {
    if (!isDrivingModeActive || _navigationSteps.isEmpty) return;

    while (_nextNavigationStepIndex < _navigationSteps.length) {
      final step = _navigationSteps[_nextNavigationStepIndex];
      final distance = Geolocator.distanceBetween(
        location.latitude,
        location.longitude,
        step.latitude,
        step.longitude,
      );

      if (step.type == 'depart') {
        _nextNavigationStepIndex++;
        continue;
      }

      if (step.type == 'arrive' && distance <= 30) {
        navigationInstruction = step.instruction;
        navigationDistanceMeters = 0;
        isDrivingModeActive = false;
        if (_announcedManeuvers.add(step.key)) {
          unawaited(
            _speakNavigationInstruction(step.instruction, _navigationSession),
          );
        }
        update();
        return;
      }

      if (distance <= 30 && step.type != 'arrive') {
        _nextNavigationStepIndex++;
        continue;
      }

      navigationInstruction = step.instruction;
      navigationDistanceMeters = distance;
      if (step.type != 'arrive' &&
          distance <= 500 &&
          _announcedManeuvers.add(step.key)) {
        final voiceMessage =
            '${"navigation_in".tr} ${distance.round()} '
            '${"navigation_meters".tr}, ${step.instruction}';
        unawaited(
          _speakNavigationInstruction(voiceMessage, _navigationSession),
        );
      }
      return;
    }

    navigationInstruction = 'navigation_arrive'.tr;
    navigationDistanceMeters = 0;
    isDrivingModeActive = false;
    update();
  }

  Future<void> drawRoute({bool force = false}) async {
    if (currentSelectedCustomerLocation == null) return;
    if (_isDrawingRoute) return;

    final LatLng start = myCurrentLocation;
    final LatLng end = currentSelectedCustomerLocation!;

    // Avoid redundant calls if the driver moved less than 35 meters and destination didn't change
    if (!force && _lastRoutedStart != null && _lastRoutedEnd != null) {
      double distMoved = Geolocator.distanceBetween(
        _lastRoutedStart!.latitude,
        _lastRoutedStart!.longitude,
        start.latitude,
        start.longitude,
      );
      if (distMoved < 35 &&
          _lastRoutedEnd!.latitude == end.latitude &&
          _lastRoutedEnd!.longitude == end.longitude &&
          polylines.isNotEmpty) {
        return;
      }
    }

    _isDrawingRoute = true;

    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${start.longitude},${start.latitude};'
        '${end.longitude},${end.latitude}'
        '?overview=full&geometries=geojson&steps=true',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final routes = data['routes'];

        if (routes != null && routes.isNotEmpty) {
          final route = routes[0];
          final List coords = route['geometry']['coordinates'];
          final List<LatLng> routePoints = coords
              .map<LatLng>((c) => LatLng(c[1], c[0]))
              .toList();

          polylines
            ..clear()
            ..add(
              Polyline(
                polylineId: const PolylineId("route"),
                points: routePoints,
                width: 6,
                color: const Color(0xFF2563EB),
                jointType: JointType.round,
                startCap: Cap.roundCap,
                endCap: Cap.roundCap,
              ),
            );
          final legs = route['legs'] as List?;
          final rawSteps = legs != null && legs.isNotEmpty
              ? (legs.first['steps'] as List? ?? const [])
              : const [];
          _replaceNavigationSteps(_parseNavigationSteps(rawSteps));
          _lastRoutedStart = start;
          _lastRoutedEnd = end;
          update();
          _isDrawingRoute = false;
          return;
        }
      }
    } catch (e) {
      print("route error: $e");
    } finally {
      _isDrawingRoute = false;
    }

    if (isDrivingModeActive && _navigationSteps.isEmpty) {
      navigationInstruction = 'navigation_route_unavailable'.tr;
      navigationDistanceMeters = null;
      update();
    }

    // Only fallback if no route has been drawn yet
    if (polylines.isEmpty) {
      polylines.add(
        Polyline(
          polylineId: const PolylineId("route_fallback"),
          points: [start, end],
          width: 5,
          color: const Color(0xFF2563EB),
          jointType: JointType.round,
        ),
      );
      _lastRoutedStart = start;
      _lastRoutedEnd = end;
      update();
    }
  }

  void updateDriverMarkerOnMap() {
    markers.removeWhere((m) => m.markerId == const MarkerId("driver_marker"));
    markers.add(
      Marker(
        markerId: const MarkerId("driver_marker"),
        position: myCurrentLocation,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      ),
    );
  }

  void getDriverProfile() {
    String? driverName = LocalStorage.getName();
    int? driverId = LocalStorage.getUserId();
    String? workingMode = LocalStorage.getWorkingMode();
    String? vehicleType = LocalStorage.getVehicleType();
    print("vehicleType: $vehicleType");
    driverData = {
      "id": driverId ?? 0,
      "name": driverName ?? "Captain",
      "working_mode": workingMode ?? "all",
      "vehicleType": vehicleType ?? "",
    };
    isAvailable = LocalStorage.getOnline() ?? true;
    update();
  }

  Future<void> getDriverOrders({bool isSilent = false}) async {
    final runningRefresh = _driverOrdersRefresh;
    if (runningRefresh != null) {
      _driverOrdersRefreshQueued = true;
      return runningRefresh;
    }

    late final Future<void> refresh;
    refresh = _runDriverOrdersRefreshes(isSilent).whenComplete(() {
      if (identical(_driverOrdersRefresh, refresh)) _driverOrdersRefresh = null;
    });
    _driverOrdersRefresh = refresh;
    return refresh;
  }

  Future<void> _runDriverOrdersRefreshes(bool isSilent) async {
    var silentRefresh = isSilent;
    do {
      _driverOrdersRefreshQueued = false;
      await _fetchDriverOrders(isSilent: silentRefresh);
      silentRefresh = true;
    } while (_driverOrdersRefreshQueued);
  }

  Future<void> _fetchDriverOrders({required bool isSilent}) async {
    if (!isSilent) {
      statusRequest = StatusRequest.loading;
      update();
    }

    final String currentMode =
        (driverData["working_mode"] ?? LocalStorage.getWorkingMode() ?? "all")
            .toString()
            .toLowerCase();

    bool hasAnySuccess = false;

    // 1. Fetch Food Delivery Orders if mode is "all" or "delivery"
    if (currentMode == "all" || currentMode == "delivery") {
      dynamic response = await homeData.getDriverOrders(driverData["id"]);
      var reqStatus = handlingData(response);

      if (reqStatus == StatusRequest.success) {
        hasAnySuccess = true;
        if (response['workingMode'] != null) {
          driverData["working_mode"] = response['workingMode'];
        }

        final rawData = response['data'] ?? response['orders'];

        ordersList.clear();
        if (rawData is Map) {
          final List orders = rawData['orders'] ?? [];
          ordersList.addAll(orders);
        } else if (rawData is List) {
          ordersList.addAll(rawData);
        }
      }
    } else {
      ordersList.clear();
    }

    // 2. Fetch Rides if mode is "all" or "ride"
    if (currentMode == "all" || currentMode == "ride") {
      dynamic nearbyResponse = await homeData.getNearbyTrips(
        driverData["vehicleType"]?.toString() ?? "",
      );
      if (handlingData(nearbyResponse) == StatusRequest.success) {
        hasAnySuccess = true;
        final data = nearbyResponse['data'];
        if (data is List) {
          nearbyTripsList.clear();
          nearbyTripsList.addAll(data);
        }
      } else {
        nearbyTripsList.clear();
      }

      dynamic myTripsResponse = await homeData.getMyTrips();
      if (myTripsResponse is Map && myTripsResponse['success'] == true) {
        hasAnySuccess = true;
        final data = myTripsResponse['data'];
        if (data is List) {
          myTripsList.clear();
          myTripsList.addAll(data);
        }
      } else {
        myTripsList.clear();
      }
    } else {
      nearbyTripsList.clear();
      myTripsList.clear();
    }

    if (hasAnySuccess || isSilent) {
      if (!isSilent) statusRequest = StatusRequest.success;

      markers.removeWhere(
        (m) =>
            m.markerId.value.startsWith('order_') ||
            m.markerId.value.startsWith('trip_'),
      );

      if (currentMode == "all" || currentMode == "delivery") {
        for (var order in ordersList) {
          final orderId = (order["id"] ?? order["orders_id"]).toString();
          final orderStatus = order["status"]?.toString().toLowerCase() ?? '';
          final bool isShipped = orderStatus == "shipped";

          // 1. موقع المطعم (نقطة استلام الطلب)
          final restLatVal = order["pickup_lat"] ?? order["restaurant_lat"];
          final restLngVal = order["pickup_lng"] ?? order["restaurant_lng"];
          if (restLatVal != null && restLngVal != null) {
            final double? rLat = double.tryParse(restLatVal.toString());
            final double? rLng = double.tryParse(restLngVal.toString());
            if (rLat != null && rLng != null && rLat != 0 && rLng != 0) {
              final String restName =
                  order["restaurant_name"]?.toString() ?? "المطعم";
              markers.add(
                Marker(
                  markerId: MarkerId("order_pickup_$orderId"),
                  position: LatLng(rLat, rLng),
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    isShipped
                        ? BitmapDescriptor.hueYellow
                        : BitmapDescriptor.hueOrange,
                  ),
                  infoWindow: InfoWindow(
                    title: "نقطة الاستلام: $restName",
                    snippet: isShipped
                        ? "تم الاستلام بنجاح"
                        : "توجه إلى المطعم لاستلام الطلب",
                  ),
                  onTap: () => animateAndSelectCustomer(rLat, rLng),
                ),
              );
            }
          }

          // 2. موقع العميل (نقطة تسليم الطلب)
          final custLatVal =
              order["dropoff_lat"] ?? order["latitude"] ?? order["address_lat"];
          final custLngVal =
              order["dropoff_lng"] ??
              order["longitude"] ??
              order["address_long"];
          if (custLatVal != null && custLngVal != null) {
            final double? cLat = double.tryParse(custLatVal.toString());
            final double? cLng = double.tryParse(custLngVal.toString());
            if (cLat != null && cLng != null && cLat != 0 && cLng != 0) {
              final String custName =
                  order["customer"] ?? order["customer_name"] ?? "العميل";
              markers.add(
                Marker(
                  markerId: MarkerId("order_dropoff_$orderId"),
                  position: LatLng(cLat, cLng),
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    isShipped
                        ? BitmapDescriptor.hueRed
                        : BitmapDescriptor.hueCyan,
                  ),
                  infoWindow: InfoWindow(
                    title: "نقطة التسليم: $custName",
                    snippet: isShipped
                        ? "توجه الآن لتسليم الطلب للعميل"
                        : "نقطة تسليم العميل",
                  ),
                  onTap: () => animateAndSelectCustomer(cLat, cLng),
                ),
              );
            }
          }
        }
      }

      if (currentMode == "all" || currentMode == "ride") {
        for (var trip in myTripsList) {
          if (trip["pickupLat"] != null && trip["pickupLng"] != null) {
            addOrderMarker(
              double.parse(trip["pickupLat"].toString()),
              double.parse(trip["pickupLng"].toString()),
              trip["id"].toString(),
              isRide: true,
            );
          }
        }

        for (var trip in nearbyTripsList) {
          if (trip["pickupLat"] != null && trip["pickupLng"] != null) {
            addOrderMarker(
              double.parse(trip["pickupLat"].toString()),
              double.parse(trip["pickupLng"].toString()),
              trip["id"].toString(),
              isRide: true,
            );
          }
        }
      }

      updateDriverMarkerOnMap();
    } else {
      if (!isSilent) statusRequest = StatusRequest.success;
    }

    update();
  }

  Future<void> toggleStatus(bool value) async {
    isAvailable = value;
    update();
    await LocalStorage.prefs.setBool('online', value);

    int? dId = LocalStorage.getUserId();
    if (dId == null || dId == 0) {
      if (driverData["id"] != null) {
        dId = int.tryParse(driverData["id"].toString());
      }
    }

    if (dId != null && dId > 0) {
      try {
        var response = await homeData.updateDriverStatus(dId, value);
        print("Driver online status updated: $response");
        CustomSnackBar.success(
          "status".tr,
          value ? "You are now online".tr : "You are now offline".tr,
        );
      } catch (e) {
        print("Error updating driver status: $e");
        CustomSnackBar.error(
          "Error".tr,
          "Could not update status on server".tr,
        );
      }
    }
  }

  bool _isSuccessfulAction(dynamic response) =>
      response is Map &&
      (response['success'] == true ||
          response['status'] == 'success' ||
          response['data'] != null);

  void _showActionFailure(dynamic response) {
    final message = response is Map && response['message'] != null
        ? response['message'].toString()
        : 'offer_action_failed'.tr;
    CustomSnackBar.error('Error'.tr, message);
  }

  Future<void> acceptDeliveryOffer(String requestId) async {
    if (!processingDeliveryOffers.add(requestId)) return;
    update();
    try {
      final response = await homeData.acceptDeliveryOffer(requestId);
      if (_isSuccessfulAction(response)) {
        CustomSnackBar.success(
          'success_title'.tr,
          'delivery_offer_accepted'.tr,
        );
        await getDriverOrders(isSilent: true);
      } else {
        _showActionFailure(response);
      }
    } finally {
      processingDeliveryOffers.remove(requestId);
      update();
    }
  }

  Future<void> rejectDeliveryOffer(String requestId) async {
    if (!processingDeliveryOffers.add(requestId)) return;
    update();
    try {
      final response = await homeData.rejectDeliveryOffer(requestId);
      if (_isSuccessfulAction(response)) {
        CustomSnackBar.success(
          'success_title'.tr,
          'delivery_offer_rejected'.tr,
        );
        await getDriverOrders(isSilent: true);
      } else {
        _showActionFailure(response);
      }
    } finally {
      processingDeliveryOffers.remove(requestId);
      update();
    }
  }

  Future<void> acceptTrip(String tripId) async {
    if (!processingTripOffers.add(tripId)) return;
    update();
    try {
      final response = await homeData.acceptTrip(tripId);
      if (_isSuccessfulAction(response)) {
        CustomSnackBar.success('success_title'.tr, 'trip_offer_accepted'.tr);
        await getDriverOrders(isSilent: true);
      } else {
        _showActionFailure(response);
      }
    } finally {
      processingTripOffers.remove(tripId);
      update();
    }
  }

  Future<void> rejectTrip(String tripId) async {
    if (!processingTripOffers.add(tripId)) return;
    update();
    try {
      final response = await homeData.rejectTrip(tripId);
      if (_isSuccessfulAction(response)) {
        CustomSnackBar.success('success_title'.tr, 'trip_offer_rejected'.tr);
        await getDriverOrders(isSilent: true);
      } else {
        _showActionFailure(response);
      }
    } finally {
      processingTripOffers.remove(tripId);
      update();
    }
  }

  Future<void> arriveTrip(String tripId) async {
    statusRequest = StatusRequest.loading;
    update();

    dynamic response = await homeData.arriveTrip(tripId);
    statusRequest = handlingData(response);
    if (statusRequest == StatusRequest.success) {
      if (response['success'] == true || response['status'] == 'success') {
        CustomSnackBar.success(
          "success_title".tr,
          "Arrival recorded successfully".tr,
        );
        await getDriverOrders();
      } else {
        CustomSnackBar.warning(
          "alert".tr,
          response['message'] ?? "Error occurred".tr,
        );
      }
    } else {
      CustomSnackBar.error("Error".tr, "Error communicating with server".tr);
    }
    update();
  }

  Future<void> startTripAction(String tripId) async {
    statusRequest = StatusRequest.loading;
    update();

    dynamic response = await homeData.startTrip(tripId);
    statusRequest = handlingData(response);
    if (statusRequest == StatusRequest.success) {
      if (response['success'] == true || response['status'] == 'success') {
        CustomSnackBar.success(
          "success_title".tr,
          "Trip started successfully".tr,
        );
        await getDriverOrders();
      } else {
        CustomSnackBar.warning(
          "alert".tr,
          response['message'] ?? "Error occurred".tr,
        );
      }
    } else {
      CustomSnackBar.error("Error".tr, "Error communicating with server".tr);
    }
    update();
  }

  Future<void> completeTripAction(String tripId) async {
    late final Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (error) {
      debugPrint(
        "Unable to get a fresh location before completing trip: $error",
      );
      CustomSnackBar.warning(
        "alert".tr,
        "trip_completion_location_unavailable".tr,
      );
      return;
    }

    Map? tripData;
    for (final trip in myTripsList) {
      if (trip is Map && trip["id"]?.toString() == tripId) {
        tripData = trip;
        break;
      }
    }
    final dropoffLat = double.tryParse(
      tripData?["dropoffLat"]?.toString() ?? "",
    );
    final dropoffLng = double.tryParse(
      tripData?["dropoffLng"]?.toString() ?? "",
    );
    if (dropoffLat == null || dropoffLng == null) {
      CustomSnackBar.warning(
        "alert".tr,
        "trip_completion_location_unavailable".tr,
      );
      return;
    }

    final distanceToDestination = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      dropoffLat,
      dropoffLng,
    );
    if (distanceToDestination > 10) {
      CustomSnackBar.warning("alert".tr, "trip_completion_too_far".tr);
      return;
    }

    statusRequest = StatusRequest.loading;
    update();

    final trackingResponse = await homeData.trackingTrip(
      tripId,
      position.latitude,
      position.longitude,
    );
    if (trackingResponse is! Map || trackingResponse["success"] != true) {
      statusRequest = StatusRequest.success;
      CustomSnackBar.error("Error".tr, "Check server connection and retry.".tr);
      update();
      return;
    }

    dynamic response = await homeData.completeTrip(tripId);
    statusRequest = handlingData(response);
    if (statusRequest == StatusRequest.success) {
      if (response['success'] == true || response['status'] == 'success') {
        CustomSnackBar.success(
          "success_title".tr,
          "Trip ended successfully".tr,
        );
        await getDriverOrders();
      } else {
        CustomSnackBar.warning(
          "alert".tr,
          response['message'] ?? "Error occurred".tr,
        );
      }
    } else {
      CustomSnackBar.error("Error".tr, "Error communicating with server".tr);
    }
    update();
  }

  void routeToOrderPhase(Map order) {
    final status = order["status"]?.toString().toLowerCase() ?? '';
    final bool isShipped = status == "shipped";

    if (!isShipped) {
      // المرحلة الأولى: التوجيه إلى المطعم لاستلام الطلب
      final restLatVal = order["pickup_lat"] ?? order["restaurant_lat"];
      final restLngVal = order["pickup_lng"] ?? order["restaurant_lng"];
      if (restLatVal != null && restLngVal != null) {
        final double? rLat = double.tryParse(restLatVal.toString());
        final double? rLng = double.tryParse(restLngVal.toString());
        if (rLat != null && rLng != null && rLat != 0 && rLng != 0) {
          animateAndSelectCustomer(rLat, rLng);
          return;
        }
      }
    }

    // المرحلة الثانية: التوجيه إلى العميل لتسليم الطلب
    final custLatVal =
        order["dropoff_lat"] ?? order["latitude"] ?? order["address_lat"];
    final custLngVal =
        order["dropoff_lng"] ?? order["longitude"] ?? order["address_long"];
    if (custLatVal != null && custLngVal != null) {
      final double? cLat = double.tryParse(custLatVal.toString());
      final double? cLng = double.tryParse(custLngVal.toString());
      if (cLat != null && cLng != null && cLat != 0 && cLng != 0) {
        animateAndSelectCustomer(cLat, cLng);
      }
    }
  }

  Future<bool> updateOrderStatus({
    required dynamic orderId,
    required String status,
    String? dasc,
    String? pin,
  }) async {
    try {
      final orderData = OrderData(Get.find());
      final dynamic response = await orderData.updateOrderStatus(
        orderId: orderId,
        status: status,
        dasc: dasc,
        pin: pin,
      );

      if (response is Map &&
          (response["status"] == "success" || response["message"] != null)) {
        await getDriverOrders(isSilent: true);
        return true;
      }
      return false;
    } catch (e) {
      print("Error in updateOrderStatus: $e");
      return false;
    }
  }

  void addOrderMarker(
    double lat,
    double lng,
    String orderId, {
    bool isRide = false,
  }) {
    markers.add(
      Marker(
        markerId: MarkerId("${isRide ? 'trip' : 'order'}_$orderId"),
        position: LatLng(lat, lng),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          isRide ? BitmapDescriptor.hueOrange : BitmapDescriptor.hueRed,
        ),
        onTap: () => animateAndSelectCustomer(lat, lng),
      ),
    );
  }

  Future<void> updateWorkingMode(String mode) async {
    statusRequest = StatusRequest.loading;
    update();

    int? dId = LocalStorage.getUserId();
    if (dId == null || dId == 0) {
      if (driverData["id"] != null) {
        dId = int.tryParse(driverData["id"].toString());
      }
    }

    dynamic response = await homeData.updateWorkingMode(dId ?? 0, mode);
    statusRequest = handlingData(response);

    if (statusRequest == StatusRequest.success) {
      driverData["working_mode"] = mode;
      await LocalStorage.setWorkingMode(mode);

      String modeName = mode == "all"
          ? "all_services".tr
          : (mode == "delivery" ? "delivery_only".tr : "rides_only".tr);

      CustomSnackBar.success(
        "success_title".tr,
        "${"Work mode changed to:".tr} $modeName",
      );

      // Auto-switch tab to fit the selected mode
      if (mode == "delivery" && selectedTab != 0) {
        selectedTab = 0;
      } else if (mode == "ride" && selectedTab == 0) {
        selectedTab = 1;
      }

      await getDriverOrders();
    } else {
      CustomSnackBar.error("alert".tr, "Failed to change work mode".tr);
      update();
    }
  }

  void switchTab(int index) {
    if (selectedTab == index) return;
    selectedTab = index;
    update();
  }

  void cleanup() {
    _refreshTimer?.cancel();
    _realtimeSocket?.dispose();
    _realtimeSocket = null;
    _tokenRefreshSubscription?.cancel();
    _navigationSession++;
    unawaited(_navigationTts.stop());
    if (LocationService.instance.onLocationChanged != null) {
      LocationService.instance.onLocationChanged = null;
    }
    positionStream?.cancel();
    mapController?.dispose();
    _connectivitySubscription?.cancel();
    _messageSubscription?.cancel();
  }

  @override
  void onClose() {
    cleanup();
    super.onClose();
  }
}

class _NavigationStep {
  const _NavigationStep({
    required this.key,
    required this.latitude,
    required this.longitude,
    required this.type,
    required this.instruction,
  });

  final String key;
  final double latitude;
  final double longitude;
  final String type;
  final String instruction;
}
