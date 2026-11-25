import 'package:get/get.dart';
import '../../controller/FaceVerificationResult.dart';
import '../../controller/StatisticsController.dart';
import '../../controller/SupportController.dart';
import '../../controller/auth/login_controller.dart';
import '../../controller/delivery_wallet_controller.dart';
import '../../controller/home_controller.dart';
import '../../controller/info_delivery_controller.dart';
import '../../controller/opportunities_controller.dart';
import '../../controller/order/order_controller.dart';
import '../../controller/order/order_details_controller.dart';
import '../../controller/shifts_controller.dart';
import '../../routes.dart';
import 'local_storage.dart';
import 'location_service.dart';

class AuthService {
  static bool _logoutInProgress = false;

  /// Completely resets session, disposes controllers, and redirects to login.
  static Future<void> logout() async {
    if (_logoutInProgress) return;
    _logoutInProgress = true;

    try {
      // 0. Stop continuous location tracking
      LocationService.instance.stopTracking();

      // 1. Cleanup HomeController active timers and subscriptions
      if (Get.isRegistered<HomeController>()) {
        try {
          Get.find<HomeController>().cleanup();
        } catch (_) {}
        Get.delete<HomeController>(force: true);
      }

      // 2. Remove all user-scoped controllers from GetX memory
      if (Get.isRegistered<OrderController>()) {
        Get.delete<OrderController>(force: true);
      }
      if (Get.isRegistered<OrderDetailsController>()) {
        Get.delete<OrderDetailsController>(force: true);
      }
      if (Get.isRegistered<StatisticsController>()) {
        Get.delete<StatisticsController>(force: true);
      }
      if (Get.isRegistered<InfoDeliveryController>()) {
        Get.delete<InfoDeliveryController>(force: true);
      }
      if (Get.isRegistered<SupportController>()) {
        Get.delete<SupportController>(force: true);
      }
      if (Get.isRegistered<DeliveryWalletController>()) {
        Get.delete<DeliveryWalletController>(force: true);
      }
      if (Get.isRegistered<ShiftsController>()) {
        Get.delete<ShiftsController>(force: true);
      }
      if (Get.isRegistered<OpportunitiesController>()) {
        Get.delete<OpportunitiesController>(force: true);
      }
      if (Get.isRegistered<FaceVerificationController>()) {
        Get.delete<FaceVerificationController>(force: true);
      }
      if (Get.isRegistered<LoginController>()) {
        Get.delete<LoginController>(force: true);
      }

      // 3. Clear auth session keys from storage
      await LocalStorage.clearSession();
    } catch (e) {
      print("⚠️ [LOGOUT ERROR] $e");
    } finally {
      // 4. Navigate back to login screen cleanly
      Get.offAllNamed(AppRoutes.login);
      _logoutInProgress = false;
    }
  }
}
