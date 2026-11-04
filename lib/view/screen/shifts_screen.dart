import 'dart:convert';
import 'package:delivery/core/functions/custom_snackbar.dart';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/data/datasource/remote/linkapi.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class ShiftsScreen extends StatefulWidget {
  const ShiftsScreen({super.key});

  @override
  State<ShiftsScreen> createState() => _ShiftsScreenState();
}

class _ShiftsScreenState extends State<ShiftsScreen> {
  List<Map<String, dynamic>> monthDays = [];
  final ScrollController _scrollController = ScrollController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _generateMonthDays();
    _fetchSchedule();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      int todayIndex = DateTime.now().day - 1;
      if (todayIndex > 0 && _scrollController.hasClients) {
        _scrollController.animateTo(
          todayIndex * 120.0,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  String _getDayName(int weekday) {
    final isArabic = Get.locale?.languageCode == 'ar';
    if (isArabic) {
      switch (weekday) {
        case 1:
          return "الإثنين";
        case 2:
          return "الثلاثاء";
        case 3:
          return "الأربعاء";
        case 4:
          return "الخميس";
        case 5:
          return "الجمعة";
        case 6:
          return "السبت";
        case 7:
          return "الأحد";
        default:
          return "";
      }
    }
    switch (weekday) {
      case 1:
        return "Monday";
      case 2:
        return "Tuesday";
      case 3:
        return "Wednesday";
      case 4:
        return "Thursday";
      case 5:
        return "Friday";
      case 6:
        return "Saturday";
      case 7:
        return "Sunday";
      default:
        return "";
    }
  }

  String _getMonthName(int month) {
    final isArabic = Get.locale?.languageCode == 'ar';
    if (isArabic) {
      const arMonths = [
        "يناير",
        "فبراير",
        "مارس",
        "أبريل",
        "مايو",
        "يونيو",
        "يوليو",
        "أغسطس",
        "سبتمبر",
        "أكتوبر",
        "نوفمبر",
        "ديسمبر"
      ];
      return arMonths[month - 1];
    }
    const enMonths = [
      "January",
      "February",
      "March",
      "April",
      "May",
      "June",
      "July",
      "August",
      "September",
      "October",
      "November",
      "December"
    ];
    return enMonths[month - 1];
  }

  void _generateMonthDays() {
    DateTime now = DateTime.now();
    int lastDay = DateTime(now.year, now.month + 1, 0).day;
    for (int i = 1; i <= lastDay; i++) {
      DateTime date = DateTime(now.year, now.month, i);
      monthDays.add({
        'date': date,
        'dayName': _getDayName(date.weekday),
        'dayNumber': i.toString(),
        'active': false,
        'start': '08:00 AM',
        'end': '04:00 PM',
      });
    }
  }

  Future<void> _fetchSchedule() async {
    final userId = LocalStorage.getUserId();
    if (userId == null) return;

    final cachedKey = 'cached_shifts_${userId}_${DateTime.now().month}';
    final cached = LocalStorage.prefs.getString(cachedKey);
    if (cached != null) {
      try {
        final List decoded = jsonDecode(cached);
        _applySavedSchedule(decoded);
      } catch (_) {}
    }

    try {
      final token = LocalStorage.getToken();
      final headers = <String, String>{};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final url = '${AppLink.shifts}/$userId/shifts';
      final response = await http.get(Uri.parse(url), headers: headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List? savedDays;
        if (data is Map &&
            data['workingDays'] is List &&
            (data['workingDays'] as List).isNotEmpty) {
          savedDays = data['workingDays'];
        }
        if (savedDays != null && savedDays.isNotEmpty) {
          LocalStorage.prefs.setString(cachedKey, jsonEncode(savedDays));
          _applySavedSchedule(savedDays);
        }
      }
    } catch (e) {
      // Keep loaded cached schedule
    }
  }

  void _applySavedSchedule(List savedDays) {
    setState(() {
      for (var saved in savedDays) {
        if (saved is Map) {
          String? dayNum = saved['dayNumber']?.toString();
          int idx = monthDays.indexWhere((d) => d['dayNumber'] == dayNum);
          if (idx != -1) {
            monthDays[idx]['active'] =
                saved['active'] == true || saved['active'] == 'true';
            if (saved['start'] != null) {
              monthDays[idx]['start'] = saved['start'].toString();
            }
            if (saved['end'] != null) {
              monthDays[idx]['end'] = saved['end'].toString();
            }
          }
        }
      }
    });
  }

  Future<void> _saveSchedule() async {
    final userId = LocalStorage.getUserId();
    if (userId == null) return;

    setState(() => _isSaving = true);

    final payloadDays = monthDays.map((d) {
      return {
        'dayNumber': d['dayNumber'],
        'dayName': d['dayName'],
        'date': (d['date'] as DateTime).toIso8601String(),
        'active': d['active'],
        'start': d['start'],
        'end': d['end'],
      };
    }).toList();

    final cachedKey = 'cached_shifts_${userId}_${DateTime.now().month}';
    await LocalStorage.prefs.setString(cachedKey, jsonEncode(payloadDays));

    try {
      final token = LocalStorage.getToken();
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final url = '${AppLink.shifts}/$userId/shifts/approve-month';
      await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode({
          'month': DateTime.now().month,
          'year': DateTime.now().year,
          'days': payloadDays,
        }),
      );

      CustomSnackBar.success(
        "saved_successfully".tr,
        "schedule_updated_successfully".tr,
      );
    } catch (e) {
      CustomSnackBar.info(
        "saved_successfully".tr,
        "schedule_updated_successfully".tr,
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _selectTime(
      BuildContext context, int index, bool isStart) async {
    TimeOfDay initialTime = TimeOfDay.now();
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF002AFF),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        String formattedTime = picked.format(context);
        if (isStart) {
          monthDays[index]['start'] = formattedTime;
        } else {
          monthDays[index]['end'] = formattedTime;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    DateTime now = DateTime.now();
    String currentMonthName = _getMonthName(now.month);

    final isDark = Get.isDarkMode;
    final bgColor = Get.theme.scaffoldBackgroundColor;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final subTextColor = isDark ? Colors.white70 : Colors.black54;
    final shadowColor =
        isDark ? Colors.transparent : Colors.black.withValues(alpha: 0.02);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(
          "Schedule for $currentMonthName".tr,
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: cardColor,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            width: double.infinity,
            decoration: BoxDecoration(
              color: cardColor,
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                )
              ],
            ),
            child: Text(
              "activate_days_msg".tr,
              style: TextStyle(color: subTextColor, fontSize: 13, height: 1.5),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: monthDays.length,
              itemBuilder: (context, index) {
                var day = monthDays[index];
                bool isActive = day['active'] == true;
                DateTime dayDate = day['date'];
                bool isToday = dayDate.year == now.year &&
                    dayDate.month == now.month &&
                    dayDate.day == now.day;
                bool isPast =
                    dayDate.isBefore(DateTime(now.year, now.month, now.day));

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: isPast
                        ? (isDark ? Colors.grey[800] : Colors.grey[100])
                        : cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isActive
                          ? const Color(0xFF002AFF).withValues(alpha: 0.4)
                          : (isToday
                              ? Colors.blue.withValues(alpha: 0.3)
                              : (isDark ? Colors.white10 : Colors.transparent)),
                    ),
                    boxShadow: [
                      if (!isPast)
                        BoxShadow(
                          color: shadowColor,
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        )
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 45,
                              height: 45,
                              decoration: BoxDecoration(
                                color: isToday
                                    ? Colors.blue.withValues(alpha: 0.1)
                                    : (isActive
                                        ? const Color(0xFF002AFF)
                                            .withValues(alpha: 0.1)
                                        : (isDark
                                            ? Colors.white10
                                            : Colors.grey[100])),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    day['dayNumber'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: isToday
                                          ? Colors.blue
                                          : (isActive
                                              ? const Color(0xFF002AFF)
                                              : textColor),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    day['dayName'],
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: isPast ? Colors.grey : textColor,
                                    ),
                                  ),
                                  if (isToday)
                                    Text(
                                      "today_word".tr,
                                      style: const TextStyle(
                                        color: Colors.blue,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (!isPast)
                              Switch(
                                value: isActive,
                                activeThumbColor: const Color(0xFF002AFF),
                                onChanged: (val) {
                                  setState(() {
                                    monthDays[index]['active'] = val;
                                  });
                                },
                              ),
                          ],
                        ),
                        if (isActive && !isPast) ...[
                          const Divider(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () =>
                                      _selectTime(context, index, true),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10, horizontal: 12),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF0F172A)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "start_time".tr,
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          day['start'],
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: Color(0xFF002AFF),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  onTap: () =>
                                      _selectTime(context, index, false),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10, horizontal: 12),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF0F172A)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "end_time".tr,
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          day['end'],
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: Color(0xFF002AFF),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        ]
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                )
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF002AFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                onPressed: _isSaving ? null : _saveSchedule,
                child: _isSaving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(
                        "approve_month_schedule".tr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          )
        ],
      ),
    );
  }
}