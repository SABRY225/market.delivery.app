import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/local_storage.dart';
import '../../routes.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const Color primaryColor = Color(0xFF002AFF);

  @override
  Widget build(BuildContext context) {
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

    final name = LocalStorage.getName() ?? "user".tr;
    final email = LocalStorage.getEmail();
    final vehicleType = LocalStorage.getVehicleType();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "profile".tr,
          style: TextStyle(
            color: textColor,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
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
          onPressed: () => Get.offAllNamed(AppRoutes.home),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            children: [
              // Profile Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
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
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 2.5,
                            ),
                          ),
                          child: const CircleAvatar(
                            radius: 44,
                            backgroundColor: Colors.white,
                            backgroundImage: AssetImage(
                              "assets/images/user.png",
                            ),
                          ),
                        ),
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : const Color(0xFF1D4ED8),
                              width: 2.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                    if (email != null && email.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        email,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (vehicleType != null && vehicleType.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.two_wheeler_rounded,
                              color: Colors.white,
                              size: 15,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              vehicleType,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // Group 1: Orders, Statistics, Reviews
              _buildMenuGroup(
                cardColor: cardColor,
                borderColor: borderColor,
                dividerColor: dividerColor,
                isDark: isDark,
                children: [
                  _buildMenuItem(
                    icon: Icons.inventory_2_rounded,
                    title: "my_orders".tr,
                    accentColor: const Color(0xFF3B82F6),
                    textColor: textColor,
                    subTextColor: subTextColor,
                    onTap: () => Get.toNamed(AppRoutes.orders),
                  ),
                  _buildMenuItem(
                    icon: Icons.bar_chart_rounded,
                    title: "statistics".tr,
                    accentColor: const Color(0xFF10B981),
                    textColor: textColor,
                    subTextColor: subTextColor,
                    onTap: () => Get.toNamed(AppRoutes.statistics),
                  ),
                  _buildMenuItem(
                    icon: Icons.star_rounded,
                    title: "customer_reviews_title".tr,
                    accentColor: const Color(0xFFF59E0B),
                    textColor: textColor,
                    subTextColor: subTextColor,
                    onTap: () => Get.toNamed(AppRoutes.reviews),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Group 2: Info, Contact, Language, Dark Mode
              _buildMenuGroup(
                cardColor: cardColor,
                borderColor: borderColor,
                dividerColor: dividerColor,
                isDark: isDark,
                children: [
                  _buildMenuItem(
                    icon: Icons.badge_rounded,
                    title: "info_delivery".tr,
                    accentColor: const Color(0xFF6366F1),
                    textColor: textColor,
                    subTextColor: subTextColor,
                    onTap: () => Get.toNamed(AppRoutes.infoDelivery),
                  ),
                  _buildMenuItem(
                    icon: Icons.support_agent_rounded,
                    title: "contact".tr,
                    accentColor: const Color(0xFF8B5CF6),
                    textColor: textColor,
                    subTextColor: subTextColor,
                    onTap: () => Get.toNamed(AppRoutes.contact),
                  ),
                  _buildMenuItem(
                    icon: Icons.language_rounded,
                    title: "app_language".tr,
                    accentColor: const Color(0xFF06B6D4),
                    textColor: textColor,
                    subTextColor: subTextColor,
                    onTap: () => Get.toNamed(AppRoutes.selectLanguage),
                  ),
                  _buildThemeSwitchItem(
                    isDark: isDark,
                    textColor: textColor,
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Logout Card
              Material(
                color: isDark
                    ? const Color(0xFFEF4444).withValues(alpha: 0.12)
                    : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () async {
                    await AuthService.logout();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(
                          alpha: isDark ? 0.3 : 0.2,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withValues(
                              alpha: isDark ? 0.2 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.logout_rounded,
                            color: Color(0xFFEF4444),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            "logout".tr,
                            style: const TextStyle(
                              color: Color(0xFFEF4444),
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: const Color(0xFFEF4444).withValues(alpha: 0.6),
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuGroup({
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
            indent: 66,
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

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required Color accentColor,
    required Color textColor,
    required Color subTextColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: subTextColor.withValues(alpha: 0.55),
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSwitchItem({
    required bool isDark,
    required Color textColor,
  }) {
    final accentColor =
        isDark ? const Color(0xFFFBBF24) : const Color(0xFF475569);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: accentColor,
              size: 21,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              "dark_mode".tr,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Switch.adaptive(
            value: isDark,
            activeTrackColor: primaryColor,
            onChanged: (value) async {
              await LocalStorage.setDarkMode(value);
              Get.changeThemeMode(value ? ThemeMode.dark : ThemeMode.light);
            },
          ),
        ],
      ),
    );
  }
}
