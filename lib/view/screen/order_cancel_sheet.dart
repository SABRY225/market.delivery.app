import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../data/datasource/remote/order_data.dart';
import '../../controller/home_controller.dart';
import '../../../core/functions/custom_snackbar.dart';
import '../../../routes.dart';

class OrderCancelSheet extends StatefulWidget {
  final Map order;
  const OrderCancelSheet({super.key, required this.order});

  @override
  State<OrderCancelSheet> createState() => _OrderCancelSheetState();
}

class _OrderCancelSheetState extends State<OrderCancelSheet> {
  static const Color primaryColor = Color(0xFF002AFF);
  static Color get textColor => Get.isDarkMode ? Colors.white : const Color(0xFF0F172A);
  static Color get subtitleColor => Get.isDarkMode ? Colors.white70 : const Color(0xFF64748B);
  static Color get cardColor => Get.isDarkMode ? const Color(0xFF1E293B) : Colors.white;
  static Color get inputColor => Get.isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

  final TextEditingController _reasonController = TextEditingController();
  File? _productImage;
  bool _isSubmitting = false;

  final ImagePicker _picker = ImagePicker();

  List<String> get _quickReasons => [
    "reason_customer_no_answer".tr,
    "reason_wrong_address".tr,
    "reason_customer_refused".tr,
    "reason_restaurant_issue".tr,
    "reason_breakdown".tr,
  ];

  bool get _isValid => _reasonController.text.trim().isNotEmpty;

  Future<void> _pickImage() async {
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
      maxWidth: 1280,
    );
    if (picked != null) {
      setState(() => _productImage = File(picked.path));
    }
  }

  Future<void> _submit() async {
    if (!_isValid) return;
    setState(() => _isSubmitting = true);

    try {
      final orderId = widget.order["id"] ?? widget.order["orders_id"];
      final reason = _reasonController.text.trim();

      final OrderData orderData = OrderData(Get.find());
      final dynamic response = await orderData.updateOrderStatus(
        orderId: orderId,
        status: "cancelled",
        dasc: reason,
      );

      setState(() => _isSubmitting = false);

      if (response is Map && (response["status"] == "success" || response["message"] != null)) {
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().getDriverOrders(isSilent: true);
        }
        // Close bottom sheet and any open order details screen, navigating back to Home
        Get.until((route) => route.settings.name == AppRoutes.home || route.isFirst);
        CustomSnackBar.success(
          "success".tr,
          "order_cancelled_success".tr,
        );
      } else {
        CustomSnackBar.error(
          "error".tr,
          response is Map && response["message"] != null
              ? response["message"].toString()
              : "order_status_update_failed".tr,
        );
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      CustomSnackBar.error("error".tr, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderId = widget.order["id"] ?? widget.order["orders_id"];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "${"cancel_order_header".tr} #$orderId",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                "customer_reason_prompt".tr,
                style: TextStyle(color: subtitleColor, fontSize: 13),
              ),
              const SizedBox(height: 12),

              // Quick reason chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickReasons.map((reason) {
                  final bool isSelected = _reasonController.text.trim() == reason;
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _reasonController.text = reason;
                      });
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.redAccent.withOpacity(0.12)
                            : (Get.isDarkMode ? Colors.white10 : const Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? Colors.redAccent : Colors.transparent,
                        ),
                      ),
                      child: Text(
                        reason,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.redAccent : textColor,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 16),

              TextField(
                controller: _reasonController,
                maxLines: 3,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: "write_reason_here".tr,
                  hintStyle: TextStyle(color: subtitleColor, fontSize: 13),
                  filled: true,
                  fillColor: inputColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                "proof_image_optional".tr,
                style: TextStyle(color: subtitleColor, fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),

              InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: double.infinity,
                  height: _productImage != null ? 160 : 90,
                  decoration: BoxDecoration(
                    color: inputColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _productImage != null
                          ? Colors.redAccent
                          : (Get.isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: _productImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.file(_productImage!, fit: BoxFit.cover),
                              Positioned(
                                top: 8,
                                left: 8,
                                child: InkWell(
                                  onTap: () => setState(() => _productImage = null),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.camera_alt_outlined,
                              color: subtitleColor,
                              size: 24,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "capture_proof_image".tr,
                              style: TextStyle(
                                color: subtitleColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: (_isValid && !_isSubmitting) ? _submit : null,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline, size: 20),
                  label: Text(
                    _isSubmitting ? "sending".tr : "confirm_undelivered".tr,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.redAccent.withOpacity(0.3),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
