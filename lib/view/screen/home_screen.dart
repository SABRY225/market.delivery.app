import 'package:delivery/controller/home_controller.dart';
import 'package:delivery/controller/settings_controller.dart';
import 'package:delivery/core/class/crud.dart';
import 'package:delivery/core/class/status_request.dart';
import 'package:delivery/core/services/auth_service.dart';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'order_cancel_sheet.dart';
import '../../core/functions/custom_snackbar.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static Color get primaryColor => const Color(0xFF002AFF);
  static Color get textColor =>
      Get.isDarkMode ? Colors.white : const Color(0xFF0F172A);
  static Color get subtitleColor =>
      Get.isDarkMode ? Colors.white70 : const Color(0xFF64748B);
  static Color get backgroundColor => Get.theme.scaffoldBackgroundColor;
  static Color get cardColor =>
      Get.isDarkMode ? const Color(0xFF1E293B) : Colors.white;
  static Color get shadowColor =>
      Get.isDarkMode ? Colors.transparent : Colors.black.withOpacity(0.1);

  @override
  Widget build(BuildContext context) {
    Get.lazyPut(() => Crud());
    final HomeController controller = Get.put(HomeController());
    Get.put(SettingsController());

    return GetBuilder<SettingsController>(
      builder: (settings) {
        return Scaffold(
          backgroundColor: backgroundColor,
          extendBodyBehindAppBar: true,

          drawer: Drawer(
            elevation: 0,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.horizontal(right: Radius.circular(32)),
            ),
            child: Container(
              color: backgroundColor,
              child: GetBuilder<HomeController>(
                builder: (controller) => Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.only(
                        top: 65,
                        bottom: 35,
                        left: 24,
                        right: 24,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primaryColor, primaryColor.withBlue(50)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: const BorderRadius.only(
                          bottomRight: Radius.circular(40),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.25),
                            blurRadius: 15,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.white24,
                              shape: BoxShape.circle,
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: CircleAvatar(
                                radius: 32,
                                backgroundColor: Color(0xFFF8FAFC),
                                child: Icon(
                                  Icons.person_rounded,
                                  size: 38,
                                  color: primaryColor,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "${controller.driverData["name"]}",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 19,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                GestureDetector(
                                  onTap: controller.hasInternet
                                      ? () => controller.toggleStatus(
                                          !controller.isAvailable,
                                        )
                                      : null,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.white30,
                                        width: 0.5,
                                      ),
                                    ),
                                    child: controller.hasInternet
                                        ? Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  color: controller.isAvailable
                                                      ? Colors.greenAccent
                                                      : Colors.white,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                controller.isAvailable
                                                    ? "Online"
                                                    : "Offline",
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          )
                                        : const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                "Offline (Connecting)",
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              SizedBox(width: 6),
                                              _AnimatedGreenDots(),
                                            ],
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 8,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          "working_mode".tr,
                          style: TextStyle(
                            color: subtitleColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    _buildServiceModeSelector(controller),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 4,
                      ),
                      child: Divider(color: Color(0xFFE2E8F0), thickness: 1),
                    ),
                    Expanded(
                      child: ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          _buildDrawerItem(
                            Icons.account_circle_outlined,
                            "profile".tr,
                            () => Get.toNamed(AppRoutes.infoDelivery),
                          ),
                          _buildDrawerItem(
                            Icons.account_balance_wallet_outlined,
                            "wallet".tr,
                            () => Get.toNamed(AppRoutes.wallet),
                          ),
                          _buildDrawerItem(
                            Icons.analytics_outlined,
                            "payments".tr,
                            () => Get.toNamed(AppRoutes.statistics),
                          ),
                          _buildDrawerItem(
                            Icons.star_rate_rounded,
                            "customer_reviews_title".tr,
                            () => Get.toNamed(AppRoutes.reviews),
                          ),
                          _buildDrawerItem(
                            Icons.mail_outline_rounded,
                            "mailbox".tr,
                            () => Get.toNamed(AppRoutes.notification),
                          ),
                          _buildDrawerItem(
                            Icons.calendar_today_outlined,
                            "schedule".tr,
                            () => Get.toNamed(AppRoutes.schedule),
                          ),
                          _buildDrawerItem(
                            Icons.work_history_outlined,
                            "shifts".tr,
                            () => Get.toNamed(AppRoutes.shifts),
                          ),
                          _buildDrawerItem(
                            Icons.local_offer_outlined,
                            "opportunities".tr,
                            () => Get.toNamed(AppRoutes.opportunities),
                          ),
                          _buildDrawerItem(
                            Icons.support_agent,
                            "contact".tr,
                            () => Get.toNamed(AppRoutes.contact),
                          ),
                          _buildDrawerItem(
                            Icons.medical_services_outlined,
                            "ambulance".tr,
                            () async {
                              final Uri phoneUri = Uri(
                                scheme: 'tel',
                                path: '123',
                              );
                              if (await canLaunchUrl(phoneUri)) {
                                await launchUrl(phoneUri);
                              } else {
                                Get.snackbar(
                                  "Error",
                                  "Cannot make call from this device",
                                );
                              }
                            },
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Divider(
                              color: Color(0xFFE2E8F0),
                              thickness: 1,
                            ),
                          ),
                          _buildDrawerItem(
                            Icons.settings_rounded,
                            "settings".tr,
                            () => Get.toNamed(AppRoutes.settings),
                          ),
                          _buildDrawerItem(
                            Icons.language_rounded,
                            "app_language".tr,
                            () => Get.toNamed(AppRoutes.selectLanguage),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 16,
                        right: 16,
                        bottom: 30,
                      ),
                      child: _buildDrawerItem(
                        Icons.logout_rounded,
                        "logout".tr,
                        () async {
                          await AuthService.logout();
                        },
                        isLogout: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            automaticallyImplyLeading: false,
            centerTitle: true,
            title: GetBuilder<HomeController>(
              builder: (controller) => _buildMainScreenStatusToggle(controller),
            ),
            actions: [
              Builder(
                builder: (context) => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 6.0,
                  ),
                  child: Container(
                    width: 45,
                    decoration: BoxDecoration(
                      color: cardColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: shadowColor,
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: Icon(Icons.menu, color: textColor, size: 24),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: GetBuilder<HomeController>(
            builder: (controller) {
              return Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: controller.kInitialCenter,
                      zoom: controller.kInitialZoom,
                    ),
                    onMapCreated: (GoogleMapController mapController) {
                      controller.mapController = mapController;
                    },
                    markers: controller.markers,
                    polylines: controller.polylines,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                  ),

                  if (controller.isDrivingModeActive)
                    Positioned(
                      top: kToolbarHeight + 40,
                      left: 16,
                      right: 80,
                      child: _buildNavigationBanner(controller),
                    ),

                  Positioned(
                    top: kToolbarHeight + 40,
                    right: 16,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: shadowColor,
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: InkWell(
                            onTap: () => Get.toNamed(AppRoutes.contact),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.headset_mic_outlined,
                                color: primaryColor,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: shadowColor,
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: InkWell(
                            onTap: () => controller.goToMyLocation(),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.my_location_rounded,
                                color: primaryColor,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  DraggableScrollableSheet(
                    initialChildSize: 0.35,
                    minChildSize: 0.15,
                    maxChildSize: 0.85,
                    builder: (context, scrollController) {
                      return Container(
                        decoration: BoxDecoration(
                          color: backgroundColor,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(32),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 20,
                              offset: const Offset(0, -6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Center(
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                width: 50,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                            _buildOrdersTripsTabSelector(controller),
                            const SizedBox(height: 16),
                            Expanded(
                              child: _buildApiBodyState(
                                controller,
                                scrollController,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildOrdersTripsTabSelector(HomeController controller) {
    final mode = (controller.driverData["working_mode"] ?? "all")
        .toString()
        .toLowerCase();
    final bool showOrders = mode == "all" || mode == "delivery";
    final bool showRides = mode == "all" || mode == "ride";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (showOrders)
            Expanded(
              child: _buildSheetTabButton(
                icon: Icons.moped_rounded,
                label: "orders".tr,
                count: controller.ordersList.length,
                isActive: controller.selectedTab == 0,
                onTap: () => controller.switchTab(0),
              ),
            ),
          if (showOrders && showRides) const SizedBox(width: 8),
          if (showRides) ...[
            Expanded(
              child: _buildSheetTabButton(
                icon: Icons.local_taxi_rounded,
                label: "my_trips".tr,
                count: controller.myTripsList.length,
                isActive: controller.selectedTab == 1,
                onTap: () => controller.switchTab(1),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildSheetTabButton(
                icon: Icons.travel_explore_rounded,
                label: "nearby_trips".tr,
                count: controller.nearbyTripsList.length,
                isActive: controller.selectedTab == 2,
                onTap: () => controller.switchTab(2),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSheetTabButton({
    required IconData icon,
    required String label,
    required int count,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isActive ? primaryColor.withOpacity(0.1) : cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive
                ? primaryColor
                : (Get.isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0)),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: isActive ? primaryColor : subtitleColor,
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: isActive ? primaryColor : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "$count",
                    style: TextStyle(
                      color: isActive ? Colors.white : subtitleColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isActive ? primaryColor : textColor,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApiBodyState(
    HomeController controller,
    ScrollController scrollController,
  ) {
    Widget content;

    if (controller.statusRequest == StatusRequest.loading) {
      content = Center(child: CircularProgressIndicator(color: primaryColor));
    } else if (controller.statusRequest == StatusRequest.failure) {
      content = SingleChildScrollView(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: 300,
          child: _buildEmptyOrdersWidget(tab: controller.selectedTab),
        ),
      );
    } else if (controller.statusRequest == StatusRequest.serverfailure ||
        controller.statusRequest == StatusRequest.offlinefailure) {
      content = SingleChildScrollView(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: 300,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.wifi_off_rounded, color: subtitleColor, size: 48),
                const SizedBox(height: 8),
                Text(
                  "Check your internet connection".tr,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: () => controller.getDriverOrders(),
                  child: Text(
                    "Retry".tr,
                    style: TextStyle(color: primaryColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      final List currentList = controller.selectedTab == 0
          ? controller.ordersList
          : (controller.selectedTab == 1
                ? controller.myTripsList
                : controller.nearbyTripsList);

      if (currentList.isEmpty) {
        content = SingleChildScrollView(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: 300,
            child: _buildEmptyOrdersWidget(tab: controller.selectedTab),
          ),
        );
      } else {
        content = ListView.builder(
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: currentList.length,
          itemBuilder: (context, index) {
            if (controller.selectedTab == 0) {
              return _buildOrderCard(currentList[index], controller);
            } else {
              return _buildTripCard(
                currentList[index],
                controller,
                isMyTrip: controller.selectedTab == 1,
              );
            }
          },
        );
      }
    }

    return RefreshIndicator(
      color: primaryColor,
      backgroundColor: cardColor,
      onRefresh: () => controller.getDriverOrders(),
      child: content,
    );
  }

  Widget _buildDrawerItem(
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isLogout = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isLogout ? Colors.red.withOpacity(0.08) : Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: isLogout ? Colors.redAccent : primaryColor,
            size: 22,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isLogout ? Colors.redAccent : textColor,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        trailing: isLogout
            ? null
            : Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Color(0xFF94A3B8),
              ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onTap: onTap,
        dense: true,
      ),
    );
  }

  Widget _buildServiceModeSelector(HomeController controller) {
    final String currentMode = controller.driverData["working_mode"] ?? "all";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Get.isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0),
          ),
        ),
        child: Row(
          children: [
            _buildModeButton(
              label: "all_services".tr,
              icon: Icons.all_inclusive_rounded,
              isActive: currentMode == "all",
              onTap: () {
                controller.updateWorkingMode("all");
              },
            ),
            _buildModeButton(
              label: "delivery_only".tr,
              icon: Icons.moped_rounded,
              isActive: currentMode == "delivery",
              onTap: () {
                controller.updateWorkingMode("delivery");
              },
            ),
            _buildModeButton(
              label: "rides_only".tr,
              icon: Icons.local_taxi_rounded,
              isActive: currentMode == "ride",
              onTap: () {
                controller.updateWorkingMode("ride");
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeButton({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isActive ? primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isActive ? Colors.white : subtitleColor,
                size: 18,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : textColor,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard(Map order, HomeController controller) {
    final String orderId = (order["orders_id"] ?? order["id"] ?? "").toString();
    final String requestId = (order["delivery_request_id"] ?? order["id"] ?? "")
        .toString();
    final bool isDeliveryOffer = order["is_delivery_offer"] == true;
    final bool isOfferProcessing = controller.processingDeliveryOffers.contains(
      requestId,
    );
    final String status = order["status"]?.toString().toLowerCase() ?? '';
    final bool isShipped = status == "shipped";

    // بيانات المطعم (نقطة الاستلام)
    final restLatVal = order["pickup_lat"] ?? order["restaurant_lat"];
    final restLngVal = order["pickup_lng"] ?? order["restaurant_lng"];
    final double? restLat = restLatVal != null
        ? double.tryParse(restLatVal.toString())
        : null;
    final double? restLng = restLngVal != null
        ? double.tryParse(restLngVal.toString())
        : null;
    final String restName = order["restaurant_name"]?.toString() ?? "المطعم";
    final String restAddress =
        order["restaurant_address"]?.toString() ??
        order["pickup_address"]?.toString() ??
        "عنوان المطعم";
    final String restPhone = order["restaurant_phone"]?.toString() ?? "";

    // بيانات العميل (نقطة التسليم)
    final custLatVal =
        order["dropoff_lat"] ?? order["latitude"] ?? order["address_lat"];
    final custLngVal =
        order["dropoff_lng"] ?? order["longitude"] ?? order["address_long"];
    final double custLat = custLatVal != null
        ? (double.tryParse(custLatVal.toString()) ?? 27.2579)
        : 27.2579;
    final double custLng = custLngVal != null
        ? (double.tryParse(custLngVal.toString()) ?? 33.8116)
        : 33.8116;
    final String customerName =
        order["customer"]?.toString() ??
        order["customer_name"]?.toString() ??
        "العميل";
    final String customerPhone =
        order["phone"]?.toString() ?? order["customer_phone"]?.toString() ?? "";
    final String dropoffAddress =
        order["dropoff_address"]?.toString() ?? "نقطة تسليم العميل";

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isShipped
              ? const Color(0xFF10B981).withOpacity(0.35)
              : const Color(0xFFF59E0B).withOpacity(0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Request number + Phase Badge + Price
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.moped_rounded,
                      color: isShipped
                          ? const Color(0xFF10B981)
                          : const Color(0xFFF59E0B),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "${"Request number #".tr} $orderId",
                        style: TextStyle(
                          color: textColor,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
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
                  color: primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "${order["total"] ?? 0} ${"egp".tr}",
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Phase indicator banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: isShipped
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isShipped
                    ? const Color(0xFFA7F3D0)
                    : const Color(0xFFFDE68A),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isShipped
                      ? Icons.directions_bike_rounded
                      : Icons.storefront_rounded,
                  size: 16,
                  color: isShipped
                      ? const Color(0xFF059669)
                      : const Color(0xFFD97706),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isShipped
                        ? "phase_2_heading_to_customer".tr
                        : "phase_1_heading_to_restaurant".tr,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isShipped
                          ? const Color(0xFF065F46)
                          : const Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 20, color: const Color(0xFFF1F5F9), thickness: 1.2),

          // 1. Restaurant / Pickup info
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              if (restLat != null && restLng != null) {
                controller.animateAndSelectCustomer(restLat, restLng);
              }
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: !isShipped
                    ? const Color(0xFFFFFBEB)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: !isShipped
                      ? const Color(0xFFFDE68A)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      size: 20,
                      color: Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "pickup_location".tr,
                          style: TextStyle(color: subtitleColor, fontSize: 11),
                        ),
                        Text(
                          restName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (restAddress.isNotEmpty)
                          Text(
                            restAddress,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: subtitleColor,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (restPhone.isNotEmpty)
                    IconButton(
                      icon: const Icon(
                        Icons.call_rounded,
                        color: Color(0xFF10B981),
                        size: 20,
                      ),
                      onPressed: () => launchUrl(Uri.parse("tel:$restPhone")),
                      visualDensity: VisualDensity.compact,
                    ),
                  IconButton(
                    icon: Icon(
                      Icons.near_me_rounded,
                      color: !isShipped ? primaryColor : subtitleColor,
                      size: 20,
                    ),
                    tooltip: "start_navigation".tr,
                    onPressed: () {
                      if (restLat != null && restLng != null) {
                        controller.animateAndSelectCustomer(restLat, restLng);
                        _startDrivingNavigation(restLat, restLng);
                      }
                    },
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          // 2. Customer / Dropoff info
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              controller.animateAndSelectCustomer(custLat, custLng);
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isShipped ? const Color(0xFFECFDF5) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isShipped
                      ? const Color(0xFFA7F3D0)
                      : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1FAE5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.person_pin_circle_rounded,
                      size: 20,
                      color: Color(0xFF059669),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "customer_label".tr,
                          style: TextStyle(color: subtitleColor, fontSize: 11),
                        ),
                        Text(
                          customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (dropoffAddress.isNotEmpty)
                          Text(
                            dropoffAddress,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: subtitleColor,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (customerPhone.isNotEmpty)
                    IconButton(
                      icon: const Icon(
                        Icons.call_rounded,
                        color: Color(0xFF10B981),
                        size: 20,
                      ),
                      onPressed: () =>
                          launchUrl(Uri.parse("tel:$customerPhone")),
                      visualDensity: VisualDensity.compact,
                    ),
                  IconButton(
                    icon: Icon(
                      Icons.near_me_rounded,
                      color: isShipped ? primaryColor : subtitleColor,
                      size: 20,
                    ),
                    tooltip: "start_navigation".tr,
                    onPressed: () {
                      controller.animateAndSelectCustomer(custLat, custLng);
                      _startDrivingNavigation(custLat, custLng);
                    },
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Primary Actions: Picked Up vs Delivered vs Cancel Sheet
          if (isDeliveryOffer) ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isOfferProcessing
                        ? null
                        : () => controller.acceptDeliveryOffer(requestId),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text("accept_delivery_offer".tr),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isOfferProcessing
                        ? null
                        : () async {
                            final confirmed = await _confirmOfferRejection(
                              "reject_delivery_offer_confirmation".tr,
                            );
                            if (confirmed) {
                              await controller.rejectDeliveryOffer(requestId);
                            }
                          },
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: Text("reject_offer".tr),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (!isShipped) ...[
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Get.dialog(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: Text("confirm_pickup_title".tr),
                          content: Text(
                            "${"confirm_pickup_prompt".tr} #$orderId",
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(),
                              child: Text(
                                "cancel".tr,
                                style: TextStyle(color: subtitleColor),
                              ),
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
                                final success = await controller
                                    .updateOrderStatus(
                                      orderId: orderId,
                                      status: "shipped",
                                    );
                                if (success) {
                                  controller.animateAndSelectCustomer(
                                    custLat,
                                    custLng,
                                  );
                                  CustomSnackBar.success(
                                    "order_pickup_success".tr,
                                    "pickup_success_heading_to_customer".tr,
                                  );
                                } else {
                                  CustomSnackBar.error(
                                    "error".tr,
                                    "pickup_confirm_failed".tr,
                                  );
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
                    },
                    icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                    label: Text(
                      "order_picked_up_button".tr,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: () {
                      Get.bottomSheet(
                        OrderCancelSheet(order: order),
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(
                        color: Colors.redAccent,
                        width: 1.2,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      "cannot_pickup".tr,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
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
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final paymentMethod =
                          order["payment"]?.toString().toLowerCase() ?? '';
                      final bool isCard =
                          paymentMethod == "visa" || paymentMethod == "card";
                      final TextEditingController pinController =
                          TextEditingController();

                      Get.dialog(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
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
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: subtitleColor,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: pinController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    hintText: "delivery_pin".tr,
                                    filled: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(),
                              child: Text(
                                "Back".tr,
                                style: TextStyle(color: subtitleColor),
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () async {
                                if (isCard &&
                                    pinController.text.trim().isEmpty) {
                                  CustomSnackBar.warning(
                                    "alert".tr,
                                    "pin_required_warning".tr,
                                  );
                                  return;
                                }
                                Get.back();
                                final success = await controller
                                    .updateOrderStatus(
                                      orderId: orderId,
                                      status: "delivered",
                                      pin: isCard
                                          ? pinController.text.trim()
                                          : null,
                                    );
                                if (success) {
                                  CustomSnackBar.success(
                                    "order_delivered_success".tr,
                                    "order_delivered_success".tr,
                                  );
                                } else {
                                  CustomSnackBar.error(
                                    "error".tr,
                                    "order_delivered_failed".tr,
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
                    },
                    icon: const Icon(Icons.check_circle_rounded, size: 18),
                    label: Text(
                      "Deliver Order".tr,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: () {
                      Get.bottomSheet(
                        OrderCancelSheet(order: order),
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(
                        color: Colors.redAccent,
                        width: 1.2,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      "undelivered_order".tr,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 8),

          // Order details link button
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () =>
                  Get.toNamed(AppRoutes.detailesOrder, arguments: order),
              icon: Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: primaryColor,
              ),
              label: Text(
                "order_details".tr,
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 6),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripCard(
    Map trip,
    HomeController controller, {
    bool isMyTrip = false,
  }) {
    double pickupLat =
        double.tryParse((trip["pickupLat"] ?? 27.2579).toString()) ?? 27.2579;
    double pickupLng =
        double.tryParse((trip["pickupLng"] ?? 33.8116).toString()) ?? 33.8116;
    double dropoffLat =
        double.tryParse((trip["dropoffLat"] ?? 27.2579).toString()) ?? 27.2579;
    double dropoffLng =
        double.tryParse((trip["dropoffLng"] ?? 33.8116).toString()) ?? 33.8116;

    final String distance =
        "${trip["calculatedDistanceKm"] ?? trip["distanceKm"] ?? '-'} ${"km".tr}";
    final String? status = trip["status"]?.toString();
    final String tripId = trip["id"].toString();
    final bool isTripOfferProcessing = controller.processingTripOffers.contains(
      tripId,
    );

    return InkWell(
      onTap: () {
        Get.toNamed(AppRoutes.tripDetails, arguments: {"tripId": trip["id"]});
      },
      borderRadius: BorderRadius.circular(24),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: primaryColor.withOpacity(0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_taxi_rounded,
                        color: primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "${"ride_request_label".tr} #${trip["id"]}",
                          style: TextStyle(
                            color: textColor,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    if (isMyTrip && status != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        margin: const EdgeInsets.only(left: 8),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          status.tr,
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        "${trip["fareAmount"] ?? 0} ${"egp".tr}",
                        style: TextStyle(
                          color: primaryColor,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Divider(height: 24, color: Color(0xFFF1F5F9), thickness: 1.2),

            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                controller.animateAndSelectCustomer(pickupLat, pickupLng);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.my_location_rounded,
                        size: 20,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "pickup_location".tr,
                            style: TextStyle(
                              color: subtitleColor,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            "${trip["pickupAddress"] ?? '-'}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.near_me_rounded,
                        size: 14,
                        color: primaryColor,
                      ),
                      tooltip: "start_navigation".tr,
                      onPressed: () {
                        controller.animateAndSelectCustomer(
                          pickupLat,
                          pickupLng,
                        );
                        _startDrivingNavigation(pickupLat, pickupLng);
                      },
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: EdgeInsets.only(left: 22, top: 2, bottom: 2),
              child: SizedBox(
                height: 16,
                child: VerticalDivider(
                  color: subtitleColor,
                  thickness: 1.5,
                  width: 1,
                ),
              ),
            ),

            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                controller.animateAndSelectCustomer(dropoffLat, dropoffLng);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.flag_rounded,
                        size: 20,
                        color: Colors.redAccent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "dropoff_location".tr,
                            style: TextStyle(
                              color: subtitleColor,
                              fontSize: 11,
                            ),
                          ),
                          Text(
                            "${trip["dropoffAddress"] ?? '-'}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.near_me_rounded,
                        size: 14,
                        color: primaryColor,
                      ),
                      tooltip: "start_navigation".tr,
                      onPressed: () {
                        controller.animateAndSelectCustomer(
                          dropoffLat,
                          dropoffLng,
                        );
                        _startDrivingNavigation(dropoffLat, dropoffLng);
                      },
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.route_outlined, size: 16, color: subtitleColor),
                const SizedBox(width: 4),
                Text(
                  distance,
                  style: TextStyle(color: subtitleColor, fontSize: 12),
                ),
                const SizedBox(width: 16),
                Icon(Icons.payments_outlined, size: 16, color: subtitleColor),
                const SizedBox(width: 4),
                Text(
                  "${trip["paymentMethod"] ?? '-'}",
                  style: TextStyle(color: subtitleColor, fontSize: 12),
                ),
              ],
            ),

            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: !isMyTrip && isTripOfferProcessing
                        ? null
                        : () {
                            if (isMyTrip) {
                              String? status = trip["status"];
                              if (status == 'accepted') {
                                controller.arriveTrip(trip["id"].toString());
                              } else if (status == 'driver_arrived') {
                                controller.startTripAction(
                                  trip["id"].toString(),
                                );
                              } else if (status == 'in_progress') {
                                controller.completeTripAction(
                                  trip["id"].toString(),
                                );
                              } else {
                                controller.animateAndSelectCustomer(
                                  pickupLat,
                                  pickupLng,
                                );
                                _startDrivingNavigation(pickupLat, pickupLng);
                              }
                            } else {
                              controller.acceptTrip(tripId);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      isMyTrip
                          ? (trip["status"] == 'accepted'
                                ? "Check-in (I'm outside)".tr
                                : (trip["status"] == 'driver_arrived'
                                      ? "Start Trip".tr
                                      : (trip["status"] == 'in_progress'
                                            ? "End Trip".tr
                                            : "start_navigation".tr)))
                          : "accept_ride".tr,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                if (!isMyTrip) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isTripOfferProcessing
                          ? null
                          : () async {
                              final confirmed = await _confirmOfferRejection(
                                "reject_trip_offer_confirmation".tr,
                              );
                              if (confirmed) {
                                await controller.rejectTrip(tripId);
                              }
                            },
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text("reject_offer".tr),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: const BorderSide(color: Colors.redAccent),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmOfferRejection(String message) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: Text("Confirmation of rejection".tr),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text("cancel".tr),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text(
              "reject_offer".tr,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  void _startDrivingNavigation(double latitude, double longitude) {
    Get.find<HomeController>().startInAppNavigation(latitude, longitude);
  }

  Widget _buildNavigationBanner(HomeController controller) {
    final distance = controller.navigationDistanceMeters;
    final distanceLabel = distance == null
        ? ''
        : distance >= 1000
        ? '${(distance / 1000).toStringAsFixed(1)} km'
        : '${distance.round()} ${"navigation_meters".tr}';

    return Card(
      color: cardColor,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.turn_right_rounded, color: primaryColor, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.navigationInstruction.isEmpty
                        ? "navigation_route_calculating".tr
                        : controller.navigationInstruction,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (distanceLabel.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      distanceLabel,
                      style: TextStyle(color: subtitleColor, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: "navigation_stop".tr,
              onPressed: controller.stopInAppNavigation,
              icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyOrdersWidget({int tab = 0}) {
    final IconData icon = tab == 0
        ? Icons.moped_rounded
        : (tab == 1 ? Icons.local_taxi_rounded : Icons.travel_explore_rounded);

    final String message = tab == 1
        ? "No accepted trips currently".tr
        : "No requests are currently available".tr;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 54, color: primaryColor),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              color: textColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainScreenStatusToggle(HomeController controller) {
    return GestureDetector(
      onTap: controller.hasInternet
          ? () => controller.toggleStatus(!controller.isAvailable)
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: controller.hasInternet
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: controller.isAvailable
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFFFF9800),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    controller.isAvailable ? "Online" : "Offline",
                    style: TextStyle(
                      color: controller.isAvailable
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFFFF9800),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              )
            : const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Offline (Connecting)",
                    style: TextStyle(
                      color: Color(0xFFFF9800),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(width: 8),
                  _AnimatedGreenDots(),
                ],
              ),
      ),
    );
  }
}

class _AnimatedGreenDots extends StatefulWidget {
  const _AnimatedGreenDots();

  @override
  __AnimatedGreenDotsState createState() => __AnimatedGreenDotsState();
}

class __AnimatedGreenDotsState extends State<_AnimatedGreenDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (index) {
            double opacity =
                0.3 + 0.7 * ((_controller.value * 5 - index) % 5) / 5.0;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.greenAccent.withOpacity(opacity.clamp(0.0, 1.0)),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
