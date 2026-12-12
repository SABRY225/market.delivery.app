import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../controller/info_delivery_controller.dart';
import '../../../core/class/status_request.dart';

class InfoDeliveryScreen extends StatelessWidget {
  const InfoDeliveryScreen({super.key});

  static const Color primaryColor = Color(0xFF002AFF);

  @override
  Widget build(BuildContext context) {
    Get.put(InfoDeliveryController());

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subTextColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final borderColor =
        isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0);
    final dividerColor =
        isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF1F5F9);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          "info_delivery".tr,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: textColor,
              size: 16,
            ),
          ),
          onPressed: () => Get.back(),
        ),
      ),
      body: GetBuilder<InfoDeliveryController>(
        builder: (controller) {
          if (controller.statusRequest == StatusRequest.loading) {
            return const Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          if (controller.statusRequest == StatusRequest.offlinefailure ||
              controller.statusRequest == StatusRequest.serverfailure) {
            final isOffline =
                controller.statusRequest == StatusRequest.offlinefailure;
            return _buildStatusState(
              icon: isOffline
                  ? Icons.wifi_off_rounded
                  : Icons.cloud_off_rounded,
              message: isOffline
                  ? "no_internet_connection".tr
                  : "server_error".tr,
              textColor: textColor,
              subTextColor: subTextColor,
              onRetry: controller.getDriverProfile,
            );
          }

          final data = controller.driverData;
          return RefreshIndicator(
            onRefresh: controller.getDriverProfile,
            color: primaryColor,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                _buildHeaderProfileCard(data, isDark),
                const SizedBox(height: 24),
                _buildSectionTitle(
                  title: "Account information is personal".tr,
                  icon: Icons.person_rounded,
                  accentColor: const Color(0xFF3B82F6),
                  textColor: textColor,
                ),
                _buildInfoGroup(
                  cardColor: cardColor,
                  borderColor: borderColor,
                  dividerColor: dividerColor,
                  isDark: isDark,
                  children: [
                    _buildDetailTile(
                      icon: Icons.email_outlined,
                      label: "e-mail".tr,
                      value: data["email"],
                      accentColor: const Color(0xFF3B82F6),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.phone_android_outlined,
                      label: "phone number".tr,
                      value: data["phone"],
                      accentColor: const Color(0xFF10B981),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: "WhatsApp".tr,
                      value: data["whatsapp"],
                      accentColor: const Color(0xFF22C55E),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.cake_outlined,
                      label: "date of birth".tr,
                      value: data["dob"],
                      accentColor: const Color(0xFFF59E0B),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.person_outline_rounded,
                      label: "Sex".tr,
                      value: data["gender"] == "male"
                          ? "male".tr
                          : "feminine".tr,
                      accentColor: const Color(0xFF8B5CF6),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildSectionTitle(
                  title: "Vehicle data".tr,
                  icon: Icons.two_wheeler_rounded,
                  accentColor: const Color(0xFF6366F1),
                  textColor: textColor,
                ),
                _buildInfoGroup(
                  cardColor: cardColor,
                  borderColor: borderColor,
                  dividerColor: dividerColor,
                  isDark: isDark,
                  children: [
                    _buildDetailTile(
                      icon: Icons.two_wheeler_outlined,
                      label: "Vehicle type".tr,
                      value: data["vehicleType"],
                      accentColor: const Color(0xFF6366F1),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.color_lens_outlined,
                      label: "Vehicle color".tr,
                      value: data["vehicleColor"],
                      accentColor: const Color(0xFFEC4899),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.badge_outlined,
                      label: "License plate number".tr,
                      value: data["plateNumber"],
                      accentColor: const Color(0xFF06B6D4),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildSectionTitle(
                  title: "Validity of documents and work".tr,
                  icon: Icons.verified_user_rounded,
                  accentColor: const Color(0xFF10B981),
                  textColor: textColor,
                ),
                _buildInfoGroup(
                  cardColor: cardColor,
                  borderColor: borderColor,
                  dividerColor: dividerColor,
                  isDark: isDark,
                  children: [
                    _buildDetailTile(
                      icon: Icons.calendar_month_outlined,
                      label: "Identity expiry".tr,
                      value: data["idExpiry"],
                      accentColor: const Color(0xFF0EA5E9),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.credit_card_outlined,
                      label: "License Expiration".tr,
                      value: data["licenseExpiry"],
                      accentColor: const Color(0xFF14B8A6),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.assignment_outlined,
                      label: "Vehicle license".tr,
                      value: data["vehicleLicenseExpiry"],
                      accentColor: const Color(0xFFF97316),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.map_outlined,
                      label: "Operating Area".tr,
                      value: data["operatingArea"],
                      accentColor: const Color(0xFF8B5CF6),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                    _buildDetailTile(
                      icon: Icons.work_outline_rounded,
                      label: "Type of work".tr,
                      value: data["workType"] == "full_time"
                          ? "Full-time".tr
                          : "partial".tr,
                      accentColor: const Color(0xFF3B82F6),
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusState({
    required IconData icon,
    required String message,
    required Color textColor,
    required Color subTextColor,
    required Future<void> Function() onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: subTextColor.withValues(alpha: 0.6)),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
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

  Widget _buildSectionTitle({
    required String title,
    required IconData icon,
    required Color accentColor,
    required Color textColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4, right: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: accentColor, size: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoGroup({
    required Color cardColor,
    required Color borderColor,
    required Color dividerColor,
    required bool isDark,
    required List<Widget> children,
  }) {
    final List<Widget> spacedChildren = [];
    for (int i = 0; i < children.length; i++) {
      spacedChildren.add(children[i]);
      if (i < children.length - 1) {
        spacedChildren.add(
          Divider(
            height: 1,
            thickness: 1,
            indent: 62,
            endIndent: 16,
            color: dividerColor,
          ),
        );
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(children: spacedChildren),
      ),
    );
  }

  Widget _buildHeaderProfileCard(Map<String, dynamic> data, bool isDark) {
    final bool isVerified = data["accountStatus"] == "approved";
    final String username = (data["username"] ?? "").toString();
    final String rating = (data["rating"] ?? "0.0").toString();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF172554)]
              : [const Color(0xFF002AFF), const Color(0xFF1D4ED8)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: isDark
            ? Border.all(color: Colors.white.withValues(alpha: 0.1))
            : null,
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.35)
                : primaryColor.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.8),
                width: 2,
              ),
            ),
            child: CircleAvatar(
              radius: 32,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username.isNotEmpty ? username : "user".tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isVerified
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isVerified
                                ? Icons.verified_rounded
                                : Icons.pending_outlined,
                            color: Colors.white,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isVerified ? "Verified" : "unVerified",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFBBF24),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            rating,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailTile({
    required IconData icon,
    required String label,
    required dynamic value,
    required Color accentColor,
    required Color textColor,
    required Color subTextColor,
  }) {
    final String displayValue =
        (value == null || value.toString().trim().isEmpty)
            ? "nothing".tr
            : value.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accentColor, size: 19),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              color: subTextColor,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              displayValue,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
