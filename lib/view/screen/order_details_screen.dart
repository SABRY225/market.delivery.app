import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:delivery/routes.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/datasource/remote/order_data.dart';
import '../../controller/home_controller.dart';
import '../../../core/functions/custom_snackbar.dart';
import 'order_cancel_sheet.dart';

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  static const Color primaryColor = Color(0xFF002AFF);
  static Color get primaryLight =>
      Get.isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF);
  static Color get textColor =>
      Get.isDarkMode ? Colors.white : const Color(0xFF0F172A);
  static Color get subtitleColor =>
      Get.isDarkMode ? Colors.white70 : const Color(0xFF64748B);
  static Color get backgroundColor => Get.theme.scaffoldBackgroundColor;
  static Color get cardColor =>
      Get.isDarkMode ? const Color(0xFF1E293B) : Colors.white;

  late Map order;
  bool _isInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final arguments = Get.arguments;
      order = arguments is Map
          ? Map.from(
              arguments["orderData"] is Map ? arguments["orderData"] : arguments,
            )
          : {};
      _isInitialized = true;
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      CustomSnackBar.error(
        "Error".tr,
        "${'could_not_call'.tr} $phoneNumber",
      );
    }
  }

  Future<void> _openMapNavigation(double lat, double lng) async {
    // Navigate back to HomeScreen and draw direction on the in-app map
    if (Get.isRegistered<HomeController>()) {
      final homeController = Get.find<HomeController>();
      homeController.navigateToTargetOnHomeMap(lat, lng);
      // Navigate to Home screen
      Get.until((route) => route.settings.name == AppRoutes.home || route.isFirst);
    } else {
      Get.offAllNamed(AppRoutes.home);
      // After frame is built, update target
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().navigateToTargetOnHomeMap(lat, lng);
        }
      });
    }
  }

  void _openChat(BuildContext context, Map order, String orderId) {
    if (!_isChatUnlocked(order)) {
      _showChatLockedDialog(context);
      return;
    }
    Get.toNamed(
      AppRoutes.chat,
      arguments: {
        "type": "order",
        "id": orderId,
        "title": "${"Chat with customer".tr} #$orderId",
      },
    );
  }

  bool _canChat(Map order) {
    final status = order["status"]?.toString().toLowerCase() ?? '';
    return status != "cancelled" && status != "canceled";
  }

  bool _isChatUnlocked(Map order) {
    final status = order["status"]?.toString().toLowerCase() ?? '';
    return const {'shipped', 'delivered', 'completed', 'success'}.contains(status);
  }

  void _showChatLockedDialog(BuildContext context) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: Color(0xFFF59E0B),
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "chat_not_available_yet".tr,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                "chat_after_pickup_notice".tr,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text("Confirm".tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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

  void _confirmPickup(BuildContext context) {
    final orderId = (order["id"] ?? order["orders_id"]).toString();

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("confirm_pickup_title".tr),
        content: Text("${"confirm_pickup_prompt".tr} #$orderId"),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text("cancel".tr, style: TextStyle(color: subtitleColor)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Get.back();
              final OrderData orderData = OrderData(Get.find());
              final dynamic response = await orderData.updateOrderStatus(
                orderId: orderId,
                status: "shipped",
              );

              if (response is Map && (response["status"] == "success" || response["message"] != null)) {
                setState(() {
                  order["status"] = "shipped";
                });
                if (Get.isRegistered<HomeController>()) {
                  Get.find<HomeController>().getDriverOrders(isSilent: true);
                }
                CustomSnackBar.success(
                  "order_pickup_success".tr,
                  "pickup_success_heading_to_customer".tr,
                );
              } else {
                CustomSnackBar.error("error".tr, "pickup_confirm_failed".tr);
              }
            },
            child: Text(
              "confirm_pickup_btn".tr,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelivery(BuildContext context) {
    final orderId = (order["id"] ?? order["orders_id"]).toString();
    final paymentMethod = order["payment"]?.toString().toLowerCase() ?? '';
    final bool isCard = paymentMethod == "visa" || paymentMethod == "card";
    final TextEditingController pinController = TextEditingController();

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Confirm Delivery".tr),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("${"are_you_sure_delivered".tr} #$orderId؟"),
            if (isCard) ...[
              const SizedBox(height: 12),
              Text(
                "enter_pin_from_customer".tr,
                style: TextStyle(fontSize: 12, color: subtitleColor),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: "delivery_pin".tr,
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text("Back".tr, style: TextStyle(color: subtitleColor)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              if (isCard && pinController.text.trim().isEmpty) {
                CustomSnackBar.warning("alert".tr, "pin_required_warning".tr);
                return;
              }
              Get.back();
              final OrderData orderData = OrderData(Get.find());
              final dynamic response = await orderData.updateOrderStatus(
                orderId: orderId,
                status: "delivered",
                pin: isCard ? pinController.text.trim() : null,
              );
              if (response is Map && (response["status"] == "success" || response["message"] != null)) {
                if (Get.isRegistered<HomeController>()) {
                  Get.find<HomeController>().getDriverOrders(isSilent: true);
                }
                Get.back(); // Back to home
                CustomSnackBar.success(
                  "order_delivered_success".tr,
                  "order_delivered_success".tr,
                );
              } else {
                CustomSnackBar.error(
                  "error".tr,
                  response is Map && response["message"] != null
                      ? response["message"].toString()
                      : "order_delivered_failed".tr,
                );
              }
            },
            child: Text(
              "Confirm".tr,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openCancelSheet(BuildContext context) {
    Get.bottomSheet(
      OrderCancelSheet(order: order),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    ).then((val) {
      if (val == true) {
        Get.until((route) => route.settings.name == AppRoutes.home || route.isFirst);
      }
    });
  }

  Widget _buildRestaurantCard(BuildContext context) {
    final String restName = order["restaurant_name"]?.toString() ?? "restaurant".tr;
    final String restAddress = order["restaurant_address"]?.toString() ??
        order["pickup_address"]?.toString() ??
        "restaurant_address".tr;
    final String restPhone = order["restaurant_phone"]?.toString() ?? "";
    final restLatVal = order["restaurant_lat"] ?? order["pickup_lat"];
    final restLngVal = order["restaurant_lng"] ?? order["pickup_lng"];
    final double? rLat = restLatVal != null ? double.tryParse(restLatVal.toString()) : null;
    final double? rLng = restLngVal != null ? double.tryParse(restLngVal.toString()) : null;

    final bool isShipped = (order["status"]?.toString().toLowerCase() ?? '') == "shipped";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: !isShipped ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
          width: !isShipped ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Get.isDarkMode ? Colors.transparent : Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront_rounded, color: Color(0xFFD97706), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: (rLat != null && rLng != null) ? () => _openMapNavigation(rLat, rLng) : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            "pickup_location".tr,
                            style: TextStyle(fontSize: 11, color: subtitleColor),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isShipped ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isShipped ? "picked_up_badge".tr : "pickup_point_badge".tr,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isShipped ? const Color(0xFF065F46) : const Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        restName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: textColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (restAddress.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.location_on_rounded, size: 13, color: primaryColor),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                restAddress,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: (rLat != null && rLng != null) ? primaryColor : subtitleColor,
                                  decoration: (rLat != null && rLng != null) ? TextDecoration.underline : TextDecoration.none,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (restPhone.isNotEmpty) ...[
                    InkWell(
                      onTap: () => _makePhoneCall(restPhone),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.call_rounded,
                          color: Color(0xFF10B981),
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (rLat != null && rLng != null) ...[
                    InkWell(
                      onTap: () => _openMapNavigation(rLat, rLng),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.directions_rounded,
                          color: primaryColor,
                          size: 19,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCard(
    BuildContext context,
    String? phone,
    String orderId,
    bool canChat,
    bool isChatUnlocked,
  ) {
    final customerName =
        order["customer"]?.toString() ??
        order["customer_name"]?.toString() ??
        'unknown_customer'.tr;
    final dropoffAddress = order["dropoff_address"]?.toString() ??
        order["customer_address"]?.toString() ??
        order["dasc"]?.toString() ??
        "";
    final custLatVal = order["dropoff_lat"] ?? order["latitude"] ?? order["address_lat"];
    final custLngVal = order["dropoff_lng"] ?? order["longitude"] ?? order["address_long"];
    final double? cLat = custLatVal != null ? double.tryParse(custLatVal.toString()) : null;
    final double? cLng = custLngVal != null ? double.tryParse(custLngVal.toString()) : null;

    final bool isShipped = (order["status"]?.toString().toLowerCase() ?? '') == "shipped";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isShipped ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
          width: isShipped ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Get.isDarkMode
                ? Colors.transparent
                : Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: isShipped ? const Color(0xFFD1FAE5) : primaryLight,
                child: Icon(
                  Icons.person_rounded,
                  color: isShipped ? const Color(0xFF059669) : primaryColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: (cLat != null && cLng != null) ? () => _openMapNavigation(cLat, cLng) : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            "customer_label".tr,
                            style: TextStyle(fontSize: 11, color: subtitleColor),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isShipped ? const Color(0xFFD1FAE5) : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isShipped ? "current_phase_delivery".tr : "dropoff_point_badge".tr,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isShipped ? const Color(0xFF065F46) : subtitleColor,
                              ),
                            ),
                          ),
                        ],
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
                      if (dropoffAddress.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.location_on_rounded, size: 13, color: primaryColor),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                dropoffAddress,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: (cLat != null && cLng != null) ? primaryColor : subtitleColor,
                                  decoration: (cLat != null && cLng != null) ? TextDecoration.underline : TextDecoration.none,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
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
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.call_rounded,
                          color: Color(0xFF10B981),
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (cLat != null && cLng != null) ...[
                    InkWell(
                      onTap: () => _openMapNavigation(cLat, cLng),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.directions_rounded,
                          color: primaryColor,
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (canChat)
                    InkWell(
                      onTap: () => _openChat(context, order, orderId),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: (!isChatUnlocked ? const Color(0xFF64748B) : primaryColor).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          !isChatUnlocked ? Icons.lock_clock_rounded : Icons.chat_bubble_rounded,
                          color: !isChatUnlocked ? const Color(0xFF64748B) : primaryColor,
                          size: 19,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(Map item) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item["name"] ?? "item".tr,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: textColor,
                ),
              ),
              if (item["description"] != null) ...[
                const SizedBox(height: 2),
                Text(
                  item["description"],
                  style: TextStyle(color: subtitleColor, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          "${item["price"] ?? 0} ${"egp".tr}",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Get.isDarkMode
                ? Colors.transparent
                : Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: textColor,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: subtitleColor),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(color: subtitleColor, fontSize: 13)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: textColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: isBold ? textColor : subtitleColor,
                fontSize: isBold ? 14 : 13,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              color: isBold ? primaryColor : textColor,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              fontSize: isBold ? 16 : 13,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List items = order["items"] is List ? order["items"] : [];
    final String? phone = order["phone"]?.toString();
    final String orderId = (order["id"] ?? order["orders_id"] ?? "").toString();
    final bool canChat = _canChat(order) && orderId.isNotEmpty;
    final bool isChatUnlocked = _isChatUnlocked(order);
    final String status = order["status"]?.toString().toLowerCase() ?? '';
    final bool isShipped = status == "shipped";

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        centerTitle: true,
        foregroundColor: textColor,
        title: Text(
          "${"Request number #".tr} $orderId",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: textColor,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // Phase Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isShipped ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isShipped ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isShipped ? Icons.directions_bike_rounded : Icons.storefront_rounded,
                    color: isShipped ? const Color(0xFF059669) : const Color(0xFFD97706),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isShipped
                              ? "phase_2_heading_to_customer".tr
                              : "phase_1_heading_to_restaurant".tr,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isShipped ? const Color(0xFF065F46) : const Color(0xFF92400E),
                          ),
                        ),
                        Text(
                          isShipped
                              ? "phase_2_desc".tr
                              : "phase_1_desc".tr,
                          style: TextStyle(
                            fontSize: 11,
                            color: isShipped ? const Color(0xFF047857) : const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 1. Restaurant Card (نقطة استلام الطلب)
            _buildRestaurantCard(context),

            const SizedBox(height: 14),

            // 2. Customer Card (نقطة تسليم الطلب)
            _buildCustomerCard(context, phone, orderId, canChat, isChatUnlocked),

            const SizedBox(height: 16),

            _sectionCard(
              title: "Appointment Details".tr,
              child: Column(
                children: [
                  _infoRow(
                    Icons.access_time_rounded,
                    "Expected delivery time".tr,
                    "${order["deliveryTime"] ?? 'not_specified'.tr}",
                  ),
                  Divider(height: 16, color: Color(0xFFF1F5F9)),
                  _infoRow(
                    Icons.calendar_today_outlined,
                    "Order Date".tr,
                    "${order["date"] ?? 'not_specified'.tr}",
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _sectionCard(
              title: "${"Products".tr} (${items.length})",
              child: items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        "order_without_products".tr,
                        style: TextStyle(color: subtitleColor, fontSize: 13),
                      ),
                    )
                  : Column(
                      children: items.asMap().entries.map<Widget>((entry) {
                        final index = entry.key;
                        final item = entry.value;
                        return Column(
                          children: [
                            _buildOrderItem(item),
                            if (index < items.length - 1)
                              Divider(height: 20, color: Color(0xFFF1F5F9)),
                          ],
                        );
                      }).toList(),
                    ),
            ),

            const SizedBox(height: 16),

            _sectionCard(
              title: "Payment Summary".tr,
              child: Column(
                children: [
                  _summaryRow(
                    "Payment Method".tr,
                    _getLocalizedPaymentMethod(order["payment"]?.toString()),
                  ),
                  _summaryRow(
                    "Delivery Fee".tr,
                    "${order["deliveryFee"] ?? 0} ${"egp".tr}",
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Divider(color: Color(0xFFE2E8F0)),
                  ),
                  _summaryRow(
                    "Total".tr,
                    "${order["total"] ?? 0} ${"egp".tr}",
                    isBold: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: cardColor,
          boxShadow: [
            BoxShadow(
              color: Get.isDarkMode
                  ? Colors.transparent
                  : Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canChat) ...[
                if (!isChatUnlocked) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Color(0xFFD97706),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "chat_available_after_pickup".tr,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFB45309),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _openChat(context, order, orderId),
                    icon: Icon(
                      !isChatUnlocked ? Icons.lock_clock_rounded : Icons.chat_bubble_outline_rounded,
                      size: 20,
                    ),
                    label: Text(
                      "Chat with customer".tr,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: !isChatUnlocked ? const Color(0xFF64748B) : primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // Actions based on Phase
              if (!isShipped) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: () => _openCancelSheet(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(
                            color: Colors.redAccent,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            "cannot_pickup".tr,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: () => _confirmPickup(context),
                        icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            "order_picked_up_button".tr,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: () => _openCancelSheet(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(
                            color: Colors.redAccent,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            "undelivered_order".tr,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: () => _confirmDelivery(context),
                        icon: const Icon(Icons.check_circle_rounded, size: 20),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            "Deliver Order".tr,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
