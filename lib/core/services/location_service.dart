import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import '../class/crud.dart';
import '../../data/datasource/remote/home_data.dart';
import 'local_storage.dart';

class LocationService extends GetxService {
  static LocationService get instance {
    if (Get.isRegistered<LocationService>()) {
      return Get.find<LocationService>();
    }
    return Get.put(LocationService(), permanent: true);
  }

  StreamSubscription<Position>? _positionStream;
  Timer? _heartbeatTimer;

  Position? currentPosition;
  final Rx<Position?> rxPosition = Rx<Position?>(null);

  Position? _lastSentPosition;
  DateTime? _lastSentTime;

  bool isTracking = false;
  bool _isUpdatingBackend = false;

  late final HomeData _homeData;

  void Function(Position position)? onLocationChanged;

  @override
  void onInit() {
    super.onInit();
    _homeData = HomeData(Crud());
  }

  /// Displays prominent disclosure required by store policies before requesting background location.
  Future<bool> _showProminentDisclosure() async {
    bool accepted = false;
    await Get.defaultDialog(
      title: "Location Access",
      titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      content: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.0),
        child: Text(
          "Halal Rider uses your precise location to provide and operate delivery services. "
          "Your location is collected while the app is running so that your delivery location "
          "can be updated in real time and shared with the platform to assign and track orders.\n\n"
          "We use your location only to provide and support delivery-related services.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14),
        ),
      ),
      barrierDismissible: false,
      confirm: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF002AFF),
        ),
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

  /// Starts continuous live location tracking whenever the app is open.
  Future<void> startTracking({bool showDisclosureIfNeeded = true}) async {
    if (isTracking) return;

    // Only track if driver session exists
    final token = LocalStorage.getToken();
    final userId = LocalStorage.getUserId();
    if (token == null || token.isEmpty || userId == null || userId <= 0) {
      debugPrint(
        "ℹ️ [LocationService] Driver not logged in yet. Tracking deferred.",
      );
      return;
    }

    // 1. Check if location services are enabled on device
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint(
        "⚠️ [LocationService] Location service is disabled on device.",
      );
      return;
    }

    // 2. Check and request location permissions
    LocationPermission permission = await Geolocator.checkPermission();
    bool isBackgroundGranted = await Permission.locationAlways.isGranted;

    if (permission == LocationPermission.denied ||
        (permission == LocationPermission.whileInUse && !isBackgroundGranted)) {
      if (showDisclosureIfNeeded) {
        bool accepted = await _showProminentDisclosure();
        if (!accepted) {
          debugPrint(
            "⚠️ [LocationService] User declined prominent disclosure.",
          );
          return;
        }
      }

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          debugPrint("⚠️ [LocationService] Permission denied.");
          return;
        }
      }

      isBackgroundGranted = await Permission.locationAlways.isGranted;
      if (!isBackgroundGranted) {
        try {
          await Permission.locationAlways.request();
        } catch (e) {
          debugPrint("ℹ️ [LocationService] Background location request: $e");
        }
      }
    }

    if (permission == LocationPermission.deniedForever) {
      debugPrint("⚠️ [LocationService] Permission permanently denied.");
      return;
    }

    isTracking = true;
    debugPrint("🟢 [LocationService] Continuous live tracking started.");

    // 3. Immediately capture and send current position
    try {
      Position initialPos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _handlePositionUpdate(initialPos, forceSend: true);
    } catch (e) {
      debugPrint("⚠️ [LocationService] Initial position error: $e");
    }

    // 4. Configure platform-specific location stream
    LocationSettings locationSettings;
    if (defaultTargetPlatform == TargetPlatform.android) {
      locationSettings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        intervalDuration: const Duration(seconds: 10),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: "Halal Rider",
          notificationText: "تحديث موقع المندوب قيد التشغيل",
          enableWakeLock: true,
        ),
      );
    } else if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      locationSettings = AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
      );
    } else {
      locationSettings = const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      );
    }

    // Cancel existing stream if any
    await _positionStream?.cancel();

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          (Position position) {
            _handlePositionUpdate(position);
          },
          onError: (err) {
            debugPrint("🔴 [LocationService Stream Error]: $err");
          },
          cancelOnError: false,
        );

    // 5. Stationary heartbeat timer (ensures update even if driver is still)
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (currentPosition != null && isTracking) {
        final now = DateTime.now();
        if (_lastSentTime == null ||
            now.difference(_lastSentTime!).inSeconds >= 25) {
          _sendLocationToBackend(currentPosition!);
        }
      }
    });
  }

  /// Handles incoming position from stream
  void _handlePositionUpdate(Position position, {bool forceSend = false}) {
    currentPosition = position;
    rxPosition.value = position;

    // Check if we should send update to server
    bool shouldSend = forceSend;
    if (!shouldSend) {
      if (_lastSentPosition == null || _lastSentTime == null) {
        shouldSend = true;
      } else {
        double distMoved = Geolocator.distanceBetween(
          _lastSentPosition!.latitude,
          _lastSentPosition!.longitude,
          position.latitude,
          position.longitude,
        );
        int secondsSinceLast = DateTime.now()
            .difference(_lastSentTime!)
            .inSeconds;

        // Send if moved at least 10 meters OR at least 25 seconds elapsed
        if (distMoved >= 10 || secondsSinceLast >= 25) {
          shouldSend = true;
        }
      }
    }

    if (shouldSend) {
      _sendLocationToBackend(position);
    }

    // Notify any active UI listener (e.g., HomeController)
    onLocationChanged?.call(position);
  }

  /// Sends location to backend API: PUT /delivery/:deliveryId/location
  Future<void> _sendLocationToBackend(Position position) async {
    if (!LocalStorage.isLoggedIn()) {
      stopTracking();
      return;
    }

    if (_isUpdatingBackend) return;

    int? driverId = LocalStorage.getUserId();
    if (driverId == null || driverId <= 0) return;

    _isUpdatingBackend = true;
    try {
      _lastSentPosition = position;
      _lastSentTime = DateTime.now();

      await _homeData.updateDriverLocation(
        driverId,
        position.latitude,
        position.longitude,
      );
      debugPrint(
        "📍 [LocationService] Sent location to server: (${position.latitude}, ${position.longitude})",
      );
    } catch (e) {
      debugPrint("🔴 [LocationService] Failed to send location: $e");
    } finally {
      _isUpdatingBackend = false;
    }
  }

  /// Stops continuous location tracking (called on logout or app termination).
  void stopTracking() {
    _positionStream?.cancel();
    _positionStream = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    isTracking = false;
    _lastSentPosition = null;
    _lastSentTime = null;
    debugPrint("🔴 [LocationService] Continuous live tracking stopped.");
  }

  @override
  void onClose() {
    stopTracking();
    super.onClose();
  }
}
