import 'dart:convert';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/data/datasource/remote/linkapi.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<dynamic> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    final userId = LocalStorage.getUserId();
    if (userId == null || userId == 0) {
      setState(() {
        _notifications = [];
        _isLoading = false;
      });
      return;
    }

    final String url = '${AppLink.deliveryStatus}/$userId/notifications';

    try {
      final token = LocalStorage.getToken();
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(Uri.parse(url), headers: headers);
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        setState(() {
          if (decoded is List) {
            _notifications = decoded;
          } else if (decoded is Map && decoded['data'] is List) {
            _notifications = decoded['data'];
          } else if (decoded is Map && decoded['notifications'] is List) {
            _notifications = decoded['notifications'];
          } else {
            _notifications = [];
          }
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${'server_connection_error'.tr}: $e"),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  Future<void> _markAsRead(dynamic notificationId, int index) async {
    if (index >= 0 && index < _notifications.length) {
      setState(() {
        _notifications[index]['read'] = true;
      });
    }

    if (notificationId == null) return;

    final userId = LocalStorage.getUserId();
    final String url =
        '${AppLink.deliveryStatus}/$userId/notifications/read/$notificationId';

    try {
      final token = LocalStorage.getToken();
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.put(Uri.parse(url), headers: headers);
      if (response.statusCode != 200) {
        await http.get(Uri.parse(url), headers: headers);
      }
    } catch (e) {
      print('Alert status update error: $e');
    }
  }

  Future<void> _markAllAsRead() async {
    setState(() {
      for (var item in _notifications) {
        if (item is Map) item['read'] = true;
      }
    });

    final userId = LocalStorage.getUserId();
    final String url =
        '${AppLink.deliveryStatus}/$userId/notifications/read-all';

    try {
      final token = LocalStorage.getToken();
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.put(Uri.parse(url), headers: headers);
      if (response.statusCode != 200) {
        await http.get(Uri.parse(url), headers: headers);
      }
    } catch (e) {
      print('Mark all as read error: $e');
    }
  }

  String _formatDateTime(dynamic dateRaw) {
    if (dateRaw == null) return '';
    DateTime? dateTime;
    if (dateRaw is DateTime) {
      dateTime = dateRaw.toLocal();
    } else {
      dateTime = DateTime.tryParse(dateRaw.toString())?.toLocal();
    }
    if (dateTime == null) return dateRaw.toString();

    final now = DateTime.now();
    final isToday = now.year == dateTime.year &&
        now.month == dateTime.month &&
        now.day == dateTime.day;
    final isYesterday = now.subtract(const Duration(days: 1)).year ==
            dateTime.year &&
        now.subtract(const Duration(days: 1)).month == dateTime.month &&
        now.subtract(const Duration(days: 1)).day == dateTime.day;

    final bool isArabic = (Get.locale?.languageCode ?? 'ar') == 'ar';

    String datePart;
    if (isToday) {
      datePart = 'today'.tr;
    } else if (isYesterday) {
      datePart = 'yesterday'.tr;
    } else {
      datePart =
          "${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}";
    }

    int hour = dateTime.hour;
    final period = isArabic
        ? (hour >= 12 ? "م" : "ص")
        : (hour >= 12 ? "PM" : "AM");
    if (hour == 0) hour = 12;
    if (hour > 12) hour -= 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final timePart = "$hour:$minute $period";

    return "$datePart  •  $timePart";
  }

  String _getLocalizedTitle(String? rawTitle) {
    if (rawTitle == null || rawTitle.isEmpty) return '';
    final bool isArabic = (Get.locale?.languageCode ?? 'ar') == 'ar';
    final title = rawTitle.trim();

    if (isArabic) {
      if (title.contains("New order available")) return "طلب جديد متاح! 🚨";
      if (title.contains("New order")) return "طلب جديد 🚚";
      if (title.contains("Order delivered successfully")) return "تم تسليم الطلب بنجاح! 🚀";
      if (title.contains("New trip available") || title.contains("New ride available")) return "رحلة جديدة متاحة 🚗";
      if (title.contains("Order cancelled") || title.contains("Order canceled")) return "تم إلغاء الطلب ❌";
      if (title.contains("Order status updated")) return "تم تحديث حالة الطلب";
      if (title.contains("Driver arrived")) return "وصل السائق إلى الموقع 📍";
      if (title.contains("Trip started")) return "بدأت الرحلة 🚗";
      if (title.contains("Trip ended") || title.contains("Trip completed")) return "اكتملت الرحلة بنجاح ✅";
      if (title.contains("FCM Token updated")) return "تم تحديث إعدادات التنبيهات";
      if (title.contains("استلام وجبتك") || title.contains("استلام الطلب من المطعم") || title.contains("picked up")) return "تم استلام الطلب من المطعم! 🛵";
      if (title.contains("تعذر تسليم") || title.contains("تعذر التسليم")) return "تعذر تسليم الطلب ❌";
      return title;
    } else {
      if (title.contains("طلب جديد متاح")) return "New order available! 🚨";
      if (title.contains("طلب جديد")) return "New order 🚚";
      if (title.contains("تم تسليم") || title.contains("تسليم الطلب")) return "Order delivered successfully! 🚀";
      if (title.contains("استلام وجبتك") || title.contains("استلام الطلب من المطعم") || title.contains("استلام الطلب")) return "Order picked up from restaurant! 🛵";
      if (title.contains("رحلة جديدة متاحة") || title.contains("مشوار جديد")) return "New trip available 🚗";
      if (title.contains("تعذر تسليم") || title.contains("تعذر التسليم")) return "Failed to deliver order ❌";
      if (title.contains("تم إلغاء") || title.contains("إلغاء الطلب")) return "Order cancelled ❌";
      if (title.contains("تحديث حالة")) return "Order status updated";
      if (title.contains("وصل السائق") || title.contains("وصل الكابتن")) return "Driver arrived at location 📍";
      if (title.contains("بدأت الرحلة") || title.contains("بدء الرحلة")) return "Trip started 🚗";
      if (title.contains("اكتملت الرحلة") || title.contains("انتهاء الرحلة")) return "Trip completed successfully ✅";
      return title;
    }
  }

  String _getLocalizedMessage(String? rawMessage) {
    if (rawMessage == null || rawMessage.isEmpty) return '';
    final bool isArabic = (Get.locale?.languageCode ?? 'ar') == 'ar';
    final msg = rawMessage.trim();

    if (isArabic) {
      if (msg.contains("FCM Token updated successfully")) {
        return "تم تحديث وتفعيل التنبيهات بنجاح.";
      }
      if (msg.contains("You have a new order worth")) {
        final match = RegExp(r'worth\s+([\d.]+)\s*(?:EGP|egp)?').firstMatch(msg);
        final price = match?.group(1) ?? '';
        return "لديك طلب جديد بقيمة $price ج.م في انتظار قبولك.";
      }
      if (msg.contains("A new ride is available") || msg.contains("new trip available")) {
        return "توجد رحلة جديدة متاحة للقبول.";
      }
      if (msg.contains("Order #") && msg.contains("delivered")) {
        final match = RegExp(r'#(\d+)').firstMatch(msg);
        final orderId = match?.group(1) ?? '';
        return "أحسنت! تم تأكيد تسليم الطلب رقم #$orderId بنجاح، وتم تسجيل العملية في حسابك.";
      }
      return msg;
    } else {
      if (msg.contains("لديك طلب جديد بقيمة")) {
        final match = RegExp(r'بقيمة\s+([\d.]+)').firstMatch(msg);
        final price = match?.group(1) ?? '';
        return "You have a new order worth $price EGP awaiting your acceptance.";
      }
      if (msg.contains("توجد رحلة جديدة متاحة للقبول") || msg.contains("رحلة جديدة متاحة")) {
        return "A new ride is available for acceptance.";
      }
      if (msg.contains("تم تأكيد تسليم الطلب") || msg.contains("تم تسليم طلبك")) {
        final match = RegExp(r'#(\d+)').firstMatch(msg);
        final orderId = match?.group(1) ?? '';
        return "Well done! Order #$orderId delivery confirmed and credited to your account.";
      }
      if (msg.contains("تم إلغاء طلبك") || msg.contains("تم إلغاء الطلب")) {
        final match = RegExp(r'#(\d+)').firstMatch(msg);
        final orderId = match?.group(1) ?? '';
        return "Order #$orderId has been cancelled.";
      }
      if (msg.contains("وصل السائق إلى نقطة الالتقاط")) {
        return "Driver has arrived at the pickup location.";
      }
      if (msg.contains("بدأت الرحلة بنجاح")) {
        return "Trip has started successfully. Have a safe trip!";
      }
      if (msg.contains("المندوب استلم") || msg.contains("تم استلام وجبتك")) {
        return "The order has been picked up from the restaurant and is on its way to you! 🛵";
      }
      if (msg.contains("تعذر تسليم طلبك") || msg.contains("سبب عدم التسليم")) {
        final match = RegExp(r'#(\d+)').firstMatch(msg);
        final orderId = match?.group(1) ?? '';
        return "Could not deliver order #$orderId. Please check order details.";
      }
      return msg;
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFF002AFF);
    final isDark = Get.isDarkMode;
    final bgColor = Get.theme.scaffoldBackgroundColor;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final titleColor = isDark ? Colors.white : Colors.black;
    final unreadBgColor =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFF0F5FF);
    final subTextColor = isDark ? Colors.white70 : Colors.grey;
    final bool isArabic = (Get.locale?.languageCode ?? 'ar') == 'ar';

    final hasUnread = _notifications.any((item) => item['read'] != true);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          title: Text(
            'notifications_center'.tr,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
          elevation: 0,
          backgroundColor: primaryColor,
          centerTitle: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(16),
            ),
          ),
          actions: [
            if (hasUnread)
              TextButton.icon(
                onPressed: _markAllAsRead,
                icon: const Icon(Icons.done_all_rounded,
                    color: Colors.white, size: 18),
                label: Text(
                  "mark_all_as_read".tr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                ),
              )
            : _notifications.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.notifications_off_outlined,
                            size: 64,
                            color: primaryColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'empty_notifications'.tr,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'notifications_will_appear_here'.tr,
                          style: TextStyle(fontSize: 14, color: subTextColor),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    color: primaryColor,
                    onRefresh: _fetchNotifications,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics()),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 12.0,
                      ),
                      itemCount: _notifications.length,
                      itemBuilder: (context, index) {
                        final item = _notifications[index];
                        final bool isRead = item['read'] == true;
                        final displayTitle = _getLocalizedTitle(item['title']);
                        final displayMessage = _getLocalizedMessage(item['message']);

                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 6.0),
                          decoration: BoxDecoration(
                            color: isRead ? cardColor : unreadBgColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isRead
                                   ? (isDark
                                      ? Colors.white10
                                      : const Color(0xFFE2E8F0))
                                  : primaryColor.withValues(alpha: 0.35),
                              width: isRead ? 1 : 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isDark
                                    ? Colors.transparent
                                    : (isRead
                                        ? Colors.black.withValues(alpha: 0.03)
                                        : primaryColor
                                            .withValues(alpha: 0.06)),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              onTap: () {
                                if (!isRead) {
                                  _markAsRead(item['id'], index);
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: isRead
                                            ? (isDark
                                                ? const Color(0xFF0F172A)
                                                : Colors.grey[100])
                                            : primaryColor
                                                .withValues(alpha: 0.12),
                                        borderRadius:
                                            BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        _getIconByType(item['type']),
                                        color: isRead
                                            ? (isDark
                                                ? Colors.white70
                                                : Colors.grey[600])
                                            : primaryColor,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  displayTitle,
                                                  style: TextStyle(
                                                    fontWeight: isRead
                                                        ? FontWeight.w600
                                                        : FontWeight.w800,
                                                    fontSize: 15,
                                                    color: isRead
                                                        ? textColor
                                                        : titleColor,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              if (!isRead)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: primaryColor,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                  child: Text(
                                                    "new".tr,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                )
                                              else
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.done_all_rounded,
                                                      size: 16,
                                                      color:
                                                          Colors.teal.shade600,
                                                    ),
                                                    const SizedBox(width: 3),
                                                    Text(
                                                      "read_status".tr,
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        color: Colors
                                                            .teal.shade600,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            displayMessage,
                                            style: TextStyle(
                                              color: isRead
                                                  ? subTextColor
                                                  : textColor,
                                              fontSize: 13,
                                              height: 1.4,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.access_time_rounded,
                                                size: 14,
                                                color: Colors.grey[500],
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                _formatDateTime(
                                                    item['createdAt'] ??
                                                        item['created_at']),
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }

  IconData _getIconByType(String? type) {
    switch (type) {
      case 'order':
      case 'order_delivered':
        return Icons.local_shipping_rounded;
      case 'offer':
        return Icons.confirmation_number_rounded;
      case 'trip':
      case 'ride':
        return Icons.local_taxi_rounded;
      case 'system':
      case 'campaign':
        return Icons.gpp_good_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }
}
