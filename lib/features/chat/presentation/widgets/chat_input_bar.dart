import 'package:flutter/material.dart';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/theme/app_theme.dart';

class ChatInputBar extends StatefulWidget {
  final PeerConnectionState connectionState;
  final ValueChanged<String> onSendMessage;
  final VoidCallback onConnectTapped;

  const ChatInputBar({
    super.key,
    required this.connectionState,
    required this.onSendMessage,
    required this.onConnectTapped,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _controller = TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final hasText = _controller.text.trim().isNotEmpty;
      if (hasText != _hasText) {
        setState(() {
          _hasText = hasText;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    widget.onSendMessage(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final isConnected = widget.connectionState.isConnected;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -1),
            blurRadius: 2,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isConnected)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.statusConnecting.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.statusConnecting.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.link_off,
                      size: 16,
                      color: AppTheme.statusConnecting,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Direct P2P channel not connected.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.statusConnecting,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.onConnectTapped,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Connect QR',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryTeal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: isConnected
                          ? 'Type a message...'
                          : 'Connect to peer to send...',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: (_) => _handleSend(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: (isConnected && _hasText) ? _handleSend : null,
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primaryTeal,
                    disabledBackgroundColor: isDark
                        ? const Color(0xFF2B3940)
                        : const Color(0xFFE0E0E0),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: isDark
                        ? const Color(0xFF53646F)
                        : const Color(0xFF9E9E9E),
                    padding: const EdgeInsets.all(12),
                  ),
                  icon: const Icon(Icons.send, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
