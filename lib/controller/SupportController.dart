import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../core/functions/custom_snackbar.dart';
import '../core/services/auth_service.dart';
import '../core/services/local_storage.dart';
import '../data/datasource/remote/linkapi.dart';

class MessageModel {
  final int? id;
  final int? senderId;
  final String? senderType;
  final String? messageText;
  final String? createdAt;
  final String? senderName;

  final bool? isSentByMeServer;

  MessageModel({
    this.id,
    this.senderId,
    this.senderType,
    this.messageText,
    this.createdAt,
    this.senderName,
    this.isSentByMeServer,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'],
      senderId: json['senderId'] ?? json['sender_id'],
      senderType: json['senderType'] ?? json['sender_type'],
      messageText: json['messageText'] ?? json['message_text'] ?? json['message'],
      createdAt: json['createdAt'] ?? json['created_at'],
      senderName: json['senderName'] ?? json['sender_name'],
      isSentByMeServer: json['isSentByMe'] is bool ? json['isSentByMe'] : null,
    );
  }

  bool get isSentByMe {
    if (isSentByMeServer != null) return isSentByMeServer!;
    if (senderType != null) return senderType == 'driver';
    return senderId == LocalStorage.getUserId();
  }
}

class SupportController extends GetxController {
  var messages = <MessageModel>[].obs;
  var isLoading = false.obs;
  var isSending = false.obs;
  Timer? _pollingTimer;

  final TextEditingController messageInputController = TextEditingController();

  int? get currentUserId => LocalStorage.getUserId();

  @override
  void onInit() {
    super.onInit();
    fetchChatHistory();
    // Auto-poll every 4 seconds to receive admin replies live
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!isSending.value) {
        fetchChatHistory(silent: true);
      }
    });
  }

  Future<void> fetchChatHistory({bool silent = false}) async {
    try {
      if (!silent) isLoading.value = true;
      final url = '${AppLink.contact}/driver/history';
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${LocalStorage.getToken()}',
      };

      final response = await http.get(
        Uri.parse(url),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          List list = data['data'];
          messages.value = list.map((m) => MessageModel.fromJson(m)).toList();
        }
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        if (!silent) {
          await AuthService.logout();
          CustomSnackBar.warning(
            'alert'.tr,
            'Session expired, please login again'.tr,
          );
        }
      } else {
        if (!silent) {
          CustomSnackBar.error('error_title'.tr, 'Failed to fetch chat log'.tr);
        }
      }
    } catch (_) {
      if (!silent) {
        CustomSnackBar.error('error_title'.tr, 'no_internet_connection'.tr);
      }
    } finally {
      if (!silent) isLoading.value = false;
    }
  }

  Future<void> sendMessage() async {
    final text = messageInputController.text.trim();
    if (text.isEmpty) return;

    final token = LocalStorage.getToken();
    if (token == null || token.isEmpty) {
      await AuthService.logout();
      CustomSnackBar.warning(
        'alert'.tr,
        'Session expired, please login again'.tr,
      );
      return;
    }

    try {
      isSending.value = true;

      final url = '${AppLink.contact}/driver/message';
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };
      final body = json.encode({'messageText': text});

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: body,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        messageInputController.clear();
        await fetchChatHistory();
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        await AuthService.logout();
        CustomSnackBar.warning(
          'alert'.tr,
          'Session expired, please login again'.tr,
        );
      } else {
        String errorMessage = 'Could not send message, try again.'.tr;
        try {
          final decoded = json.decode(response.body);
          if (decoded['message'] != null) {
            errorMessage = decoded['message'];
          } else if (decoded['error'] != null) {
            errorMessage = decoded['error'];
          }
        } catch (_) {}
        CustomSnackBar.error('error_title'.tr, errorMessage);
      }
    } catch (_) {
      CustomSnackBar.error('error_title'.tr, 'no_internet_connection'.tr);
    } finally {
      isSending.value = false;
    }
  }

  @override
  void onClose() {
    _pollingTimer?.cancel();
    messageInputController.dispose();
    super.onClose();
  }
}