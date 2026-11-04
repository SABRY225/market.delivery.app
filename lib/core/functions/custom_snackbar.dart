import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum SnackType { success, error, warning, info }

class CustomSnackBar {
  static void show({
    required String title,
    required String message,
    SnackType type = SnackType.info,
    SnackPosition position = SnackPosition.BOTTOM,
    Duration duration = const Duration(seconds: 3),
  }) {
    Color bg;
    IconData icon;

    switch (type) {
      case SnackType.success:
        bg = const Color(0xFF15803D); // Solid vibrant dark green
        icon = Icons.check_circle_rounded;
        break;
      case SnackType.error:
        bg = const Color(0xFFDC2626); // Solid vibrant red
        icon = Icons.error_rounded;
        break;
      case SnackType.warning:
        bg = const Color(0xFFD97706); // Solid amber/orange
        icon = Icons.warning_rounded;
        break;
      case SnackType.info:
      default:
        bg = const Color(0xFF0F172A); // Solid deep slate
        icon = Icons.info_rounded;
        break;
    }

    Get.snackbar(
      title,
      message,
      snackPosition: position,
      backgroundColor: bg,
      colorText: Colors.white,
      titleText: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      messageText: Text(
        message,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      icon: Icon(icon, color: Colors.white, size: 26),
      shouldIconPulse: false,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      borderRadius: 14,
      duration: duration,
      boxShadows: [
        BoxShadow(
          color: Colors.black.withOpacity(0.35),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static void success(String title, String message, {SnackPosition position = SnackPosition.BOTTOM}) {
    show(title: title, message: message, type: SnackType.success, position: position);
  }

  static void error(String title, String message, {SnackPosition position = SnackPosition.BOTTOM}) {
    show(title: title, message: message, type: SnackType.error, position: position);
  }

  static void warning(String title, String message, {SnackPosition position = SnackPosition.BOTTOM}) {
    show(title: title, message: message, type: SnackType.warning, position: position);
  }

  static void info(String title, String message, {SnackPosition position = SnackPosition.BOTTOM}) {
    show(title: title, message: message, type: SnackType.info, position: position);
  }
}
