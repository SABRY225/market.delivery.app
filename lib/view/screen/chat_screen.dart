import 'dart:async';

import 'package:delivery/core/class/crud.dart';
import 'package:delivery/data/datasource/remote/chat_data.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatData _chatData = ChatData(Crud());
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map> _messages = [];
  Timer? _refreshTimer;
  String _type = '';
  String _id = '';
  String _title = '';
  String? _error;
  bool _loading = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final arguments = Get.arguments;
    if (arguments is Map) {
      _type = arguments['type']?.toString() ?? '';
      _id = arguments['id']?.toString() ?? '';
      _title = arguments['title']?.toString() ?? '';
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMessages());
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _loadMessages(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    if (_loading) return;
    if (!{'order', 'trip'}.contains(_type) || _id.isEmpty) {
      setState(() {
        _error = 'Unable to load messages'.tr;
      });
      return;
    }
    final shouldScroll =
        !_scrollController.hasClients ||
        _scrollController.position.maxScrollExtent -
                _scrollController.position.pixels <
            100;
    _loading = true;
    setState(() {});
    final response = await _chatData.getMessages(_type, _id);
    if (!mounted) return;

    if (response is Map && response['data'] is List) {
      _messages
        ..clear()
        ..addAll(
          (response['data'] as List).whereType<Map>().map(
            (message) => Map.from(message),
          ),
        );
      _error = null;
    } else {
      if (_type == 'order') {
        _error = "chat_after_pickup_notice".tr;
      } else {
        _error = 'Unable to load messages'.tr;
      }
    }

    _loading = false;
    setState(() {});
    if (shouldScroll) _scrollToBottom();
  }

  Future<void> _sendMessage() async {
    final messageText = _messageController.text.trim();
    if (messageText.isEmpty || _sending) return;

    setState(() => _sending = true);
    final response = await _chatData.sendMessage(_type, _id, messageText);
    if (!mounted) return;

    if (response is Map && response['data'] is Map) {
      _messageController.clear();
      await _loadMessages();
    } else {
      Get.snackbar(
        'Error'.tr,
        'Could not send message, try again.'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
    }

    if (mounted) setState(() => _sending = false);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTime(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    final hour = (date.hour % 12 == 0 ? 12 : date.hour % 12).toString();
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Get.isDarkMode ? Colors.white : const Color(0xFF0F172A);
    final backgroundColor = Get.theme.scaffoldBackgroundColor;
    final bool isChatDisabled = _type == 'order' && _error != null && _messages.isEmpty;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(_title.isEmpty ? 'Chat'.tr : _title),
        foregroundColor: textColor,
        backgroundColor: backgroundColor,
        actions: [
          IconButton(
            onPressed: _loadMessages,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh'.tr,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessages()),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      enabled: !isChatDisabled,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: isChatDisabled
                            ? 'order_pickup_notice'.tr
                            : 'Type a message'.tr,
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: (_sending || isChatDisabled) ? null : _sendMessage,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    if (_loading && _messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _messages.isEmpty) {
      final isOrderNotice = _type == 'order';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: (isOrderNotice ? const Color(0xFFF59E0B) : Colors.redAccent).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isOrderNotice ? Icons.storefront_rounded : Icons.error_outline_rounded,
                  color: isOrderNotice ? const Color(0xFFF59E0B) : Colors.redAccent,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isOrderNotice ? "chat_not_available_yet".tr : 'Unable to load messages'.tr,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _loadMessages,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text('Retry'.tr),
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_messages.isEmpty) {
      return Center(child: Text('No messages yet'.tr));
    }

    return RefreshIndicator(
      onRefresh: _loadMessages,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _messages.length,
        itemBuilder: (context, index) {
          final message = _messages[index];
          final isMine = message['isSentByMe'] == true;
          final color = isMine
              ? const Color(0xFF002AFF)
              : (Get.isDarkMode ? const Color(0xFF1E293B) : Colors.white);

          return Align(
            alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  if (!isMine)
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    message['messageText']?.toString() ?? '',
                    style: TextStyle(
                      color: isMine
                          ? Colors.white
                          : (Get.isDarkMode
                                ? Colors.white
                                : const Color(0xFF0F172A)),
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message['createdAt']),
                    style: TextStyle(
                      color: isMine ? Colors.white70 : Colors.grey,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
