import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:delivery/core/services/local_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:delivery/core/functions/handling_data_controller.dart';
import 'package:delivery/data/datasource/remote/home_data.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/class/status_request.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/functions/custom_snackbar.dart';

class HomeController extends GetxController {
  StatusRequest statusRequest = StatusRequest.none;
  bool isAvailable = true;
  bool hasInternet = true;
  StreamSubscription? _connectivitySubscription;
  bool _isDrawingRoute = false;
  LatLng? _lastRoutedStart;
  LatLng? _lastRoutedEnd;

  List ordersList = [];
  List myTripsList = [];
  List nearbyTripsList = [];

  int selectedTab = 0;

  Map driverData = {};

  late HomeData homeData;

  GoogleMapController? mapController;
  final LatLng kInitialCenter = const LatLng(27.2579, 33.8116);
  final double kInitialZoom = 13.0;

  LatLng myCurrentLocation = const LatLng(27.2579, 33.8116);

  LatLng? currentSelectedCustomerLocation;

  StreamSubscription<Position>? positionStream;

  Set<Marker> markers = {};
  Set<Polyline> polylines = {};

  Timer? _refreshTimer;

  @override
  void onInit() {
    homeData = HomeData(Get.find());
    getDriverProfile();
    getDriverOrders();
    startLiveLocationTracking();
    _checkInitialInternet();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      _updateConnectionStatus,
    );
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      getDriverOrders(isSilent: true);
    });
    super.onInit();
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
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    bool isBackgroundGranted = await Permission.locationAlways.isGranted;

    if (permission == LocationPermission.denied ||
        (permission == LocationPermission.whileInUse && !isBackgroundGranted)) {
      bool userAccepted = await _showProminentDisclosure();
      if (!userAccepted) return;

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever)
          return;
      }

      isBackgroundGranted = await Permission.locationAlways.isGranted;
      if (!isBackgroundGranted) {
        await Permission.locationAlways.request();
      }
    }

    if (permission == LocationPermission.deniedForever) return;

    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    );

    positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          (Position position) {
            myCurrentLocation = LatLng(position.latitude, position.longitude);
            updateDriverMarkerOnMap();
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
          },
        );
  }

  void animateAndSelectCustomer(double customerLat, double customerLng) {
    currentSelectedCustomerLocation = LatLng(customerLat, customerLng);
    mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(currentSelectedCustomerLocation!, 15.5),
    );
    drawRoute(force: true);
  }

  void goToMyLocation() {
    mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(myCurrentLocation, 15.5),
    );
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
        '?overview=full&geometries=geojson',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final routes = data['routes'];

        if (routes != null && routes.isNotEmpty) {
          final List coords = routes[0]['geometry']['coordinates'];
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
          var lat = order["latitude"] ?? order["address_lat"];
          var lng = order["longitude"] ?? order["address_long"];
          if (lat != null && lng != null) {
            addOrderMarker(
              double.parse(lat.toString()),
              double.parse(lng.toString()),
              (order["id"] ?? order["orders_id"]).toString(),
              isRide: false,
            );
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
        CustomSnackBar.error("Error".tr, "Could not update status on server".tr);
      }
    }
  }

  Future<void> applyForTrip(String tripId) async {
    statusRequest = StatusRequest.loading;
    update();

    dynamic response = await homeData.applyForTrip(tripId, driverData["id"]);
    statusRequest = handlingData(response);
    print(response);
    if (statusRequest == StatusRequest.success) {
      if (response['status'] == 'success' || response['success'] == true) {
        CustomSnackBar.success(
          "success_title".tr,
          "Trip accepted successfully".tr,
        );
        await getDriverOrders();
      } else {
        CustomSnackBar.warning(
          "alert".tr,
          response['message'] ?? "Sorry, trip no longer available".tr,
        );
      }
    } else {
      CustomSnackBar.error(
        "Error".tr,
        "Error communicating with server".tr,
      );
    }

    update();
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
      CustomSnackBar.error(
        "Error".tr,
        "Error communicating with server".tr,
      );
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
      CustomSnackBar.error(
        "Error".tr,
        "Error communicating with server".tr,
      );
    }
    update();
  }

  Future<void> completeTripAction(String tripId) async {
    statusRequest = StatusRequest.loading;
    update();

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
      CustomSnackBar.error(
        "Error".tr,
        "Error communicating with server".tr,
      );
    }
    update();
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
      CustomSnackBar.error(
        "alert".tr,
        "Failed to change work mode".tr,
      );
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
    positionStream?.cancel();
    mapController?.dispose();
    _connectivitySubscription?.cancel();
  }

  @override
  void onClose() {
    cleanup();
    super.onClose();
  }
}
