import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../routes.dart';
import '../../controller/trip_details_controller.dart';
import '../../core/class/status_request.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/datasource/remote/home_data.dart';

class TripDetailsScreen extends StatelessWidget {
  const TripDetailsScreen({super.key});

  static Color get primaryColor => const Color(0xFF002AFF);
  static Color get textColor =>
      Get.isDarkMode ? Colors.white : const Color(0xFF0F172A);
  static Color get subtitleColor =>
      Get.isDarkMode ? Colors.white70 : const Color(0xFF64748B);
  static Color get backgroundColor => Get.theme.scaffoldBackgroundColor;
  static Color get cardColor =>
      Get.isDarkMode ? const Color(0xFF1E293B) : Colors.white;

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      Get.snackbar(
        "Error".tr,
        "${'could_not_call'.tr} $phoneNumber",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    }
  }

  void _openChat(String tripId) {
    Get.toNamed(
      AppRoutes.chat,
      arguments: {
        "type": "trip",
        "id": tripId,
        "title": "${"Chat with customer".tr} #$tripId",
      },
    );
  }

  String _getLocalizedStatus(String? status) {
    if (status == null || status.isEmpty) return "not_specified".tr;
    switch (status.toLowerCase()) {
      case "pending":
        return "pending_status".tr;
      case "accepted":
        return "accepted".tr;
      case "driver_arrived":
      case "arrived":
        return "driver_arrived".tr;
      case "in_progress":
      case "started":
        return "in_progress".tr;
      case "completed":
      case "delivered":
      case "success":
        return "completed".tr;
      case "cancelled":
      case "canceled":
        return "cancelled".tr;
      default:
        return status;
    }
  }

  String _getLocalizedPaymentMethod(String? payment) {
    if (payment == null || payment.isEmpty || payment == "-") {
      return "not_specified".tr;
    }
    switch (payment.toLowerCase()) {
      case "cash":
      case "cod":
        return "cash".tr;
      case "wallet":
        return "wallet".tr;
      case "card":
      case "online":
        return "online_payment".tr;
      default:
        return payment;
    }
  }

  @override
  Widget build(BuildContext context) {
    Get.put(TripDetailsController(homeData: HomeData(Get.find())));
    return GetBuilder<TripDetailsController>(
      builder: (controller) {
        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            centerTitle: true,
            foregroundColor: textColor,
            title: Text(
              "${"Trip Details".tr} #${controller.tripId}",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: textColor,
              ),
            ),
          ),
          body: SafeArea(child: _buildBody(controller)),
        );
      },
    );
  }

  Widget _buildBody(TripDetailsController controller) {
    if (controller.statusRequest == StatusRequest.loading) {
      return Center(child: CircularProgressIndicator(color: primaryColor));
    } else if (controller.statusRequest == StatusRequest.failure ||
        controller.statusRequest == StatusRequest.serverfailure ||
        controller.statusRequest == StatusRequest.offlinefailure) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline_rounded, size: 48, color: subtitleColor),
              const SizedBox(height: 16),
              Text(
                "Error fetching trip details".tr,
                style: TextStyle(color: textColor, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => controller.getTripDetails(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text("Retry".tr),
              ),
            ],
          ),
        ),
      );
    }

    final trip = controller.tripDetails;
    if (trip.isEmpty) return const SizedBox();

    final customer = trip['customer'] ?? {};
    final user = customer['user'] ?? {};
    final String customerName =
        user['name']?.toString() ??
        trip['customer_name']?.toString() ??
        'unknown_customer'.tr;
    final String? phone =
        customer['phone']?.toString() ?? trip['customer_phone']?.toString();
    final String status = trip["status"]?.toString().toLowerCase() ?? '';
    final bool isCancelled = status == 'cancelled' || status == 'canceled';

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        _buildCustomerCard(customerName, phone, controller.tripId, isCancelled),
        if (!isCancelled) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openChat(controller.tripId),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
              label: Text(
                "Chat with customer".tr,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),

        _sectionCard(
          title: "Trip Route".tr,
          child: Column(
            children: [
              _addressRow(
                Icons.my_location_rounded,
                "Pickup point".tr,
                trip["pickupAddress"]?.toString() ?? 'not_specified'.tr,
                color: Colors.blue,
              ),
              Padding(
                padding: const EdgeInsets.only(right: 18, left: 18),
                child: Row(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      width: 2,
                      height: 24,
                      color: Colors.grey.shade400,
                    ),
                  ],
                ),
              ),
              _addressRow(
                Icons.location_on_rounded,
                "Drop-off point".tr,
                trip["dropoffAddress"]?.toString() ?? 'not_specified'.tr,
                color: Colors.red,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _sectionCard(
          title: "Trip Information".tr,
          child: Column(
            children: [
              _infoRow(
                Icons.attach_money_rounded,
                "Fare".tr,
                "${trip["fareAmount"] ?? '0'} ${"egp".tr}",
                valueColor: primaryColor,
              ),
              Divider(height: 20, color: Colors.grey.withOpacity(0.15)),
              _infoRow(
                Icons.payment_rounded,
                "Payment Method".tr,
                _getLocalizedPaymentMethod(trip["paymentMethod"]?.toString()),
              ),
              Divider(height: 20, color: Colors.grey.withOpacity(0.15)),
              _infoRow(
                Icons.route_rounded,
                "Distance".tr,
                "${trip["distanceKm"] ?? '-'} ${"km_unit".tr}",
              ),
              Divider(height: 20, color: Colors.grey.withOpacity(0.15)),
              _infoRow(
                Icons.info_outline_rounded,
                "Status".tr,
                _getLocalizedStatus(trip["status"]?.toString()),
                valueColor: isCancelled
                    ? Colors.red
                    : (status == 'completed' ? Colors.green : primaryColor),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildCustomerCard(
    String customerName,
    String? phone,
    String tripId,
    bool isCancelled,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Get.isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: primaryColor.withOpacity(0.1),
            child: Icon(Icons.person_rounded, color: primaryColor, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "passenger_label".tr,
                  style: TextStyle(color: subtitleColor, fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  customerName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: textColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (phone != null && phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    phone,
                    style: TextStyle(color: subtitleColor, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (phone != null && phone.isNotEmpty) ...[
                InkWell(
                  onTap: () => _makePhoneCall(phone),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.call_rounded,
                      color: Colors.green,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (!isCancelled)
                InkWell(
                  onTap: () => _openChat(tripId),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.chat_bubble_rounded,
                      color: primaryColor,
                      size: 20,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Get.isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: textColor,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _addressRow(IconData icon, String label, String address, {Color? color}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: color ?? subtitleColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                address,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String value, {
    Color? color,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 20, color: color ?? subtitleColor),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(color: subtitleColor, fontSize: 13),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor ?? textColor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
