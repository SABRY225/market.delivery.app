import 'controller/locale_controller.dart';
import 'core/localization/translation.dart';
import 'core/services/local_storage.dart';
import 'core/services/location_service.dart';
import 'core/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'routes.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:camera/camera.dart';

late CameraDescription firstCamera;

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  await LocalStorage.init();
  if (!LocalStorage.getNotifications()) {
    return;
  }
  debugPrint("FCM background message: ${message.messageId}");
  // Android system natively displays the notification when message.notification != null.
  // We only show a local notification for data-only messages to avoid duplicate alerts.
  if (message.notification == null && message.data.isNotEmpty) {
    await NotificationService.init(requestPermission: false);
    await NotificationService.showNotification(
      title: message.data["title"] ?? "طلب جديد",
      body: message.data["body"] ?? message.data["message"] ?? "",
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final cameras = await availableCameras();
    firstCamera = cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );
  } catch (e) {
    debugPrint("Camera initialization error: $e");
  }
  if (defaultTargetPlatform == TargetPlatform.android) {
    await Firebase.initializeApp();
  } else {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyBmJEbx3gCHxmjxQyg-oP2DKlHJPGXFh68',
        appId: '1:862339284408:web:8cd540137167fd488be34d',
        messagingSenderId: '862339284408',
        projectId: 'restaurant-3958c',
      ),
    );
  }

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  FirebaseMessaging messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(alert: true, badge: true, sound: true);

  await LocalStorage.init();

  final LocationService locationService = Get.put(
    LocationService(),
    permanent: true,
  );
  if (LocalStorage.isLoggedIn()) {
    locationService.startTracking();
  }

  final LocaleController localeController = Get.put(LocaleController());

  String startRoute = await localeController.checkInitialRoute();

  await NotificationService.init();
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    if (!LocalStorage.getNotifications()) return;
    if (message.notification != null) {
      await NotificationService.showNotification(
        title: message.notification!.title ?? "",
        body: message.notification!.body ?? "",
      );
    }
  });
  runApp(AtelierApp(initialRoute: startRoute));
}

class AtelierApp extends StatelessWidget {
  final String initialRoute;

  const AtelierApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    LocaleController localeController = Get.find();

    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Halal Rider',
      translations: MyTranslations(),
      locale: localeController.initialLocale,

      initialRoute: initialRoute,

      routes: AppRoutes.routes,

      themeMode: LocalStorage.getDarkMode() ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        primaryColor: const Color(0xFF002AFF),
      ),
      darkTheme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        primaryColor: const Color(0xFF002AFF),
      ),
    );
  }
}
