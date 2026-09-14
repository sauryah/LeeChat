import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:leechat/core/models/chat_message.dart';
import 'package:leechat/core/theme/app_theme.dart';
import 'package:leechat/core/utils/formatters.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const MessageBubble({
    super.key,
    required this.message,
  });

  Widget _buildDeliveryIndicator() {
    switch (message.deliveryState) {
      case MessageDeliveryState.sending:
        return const Icon(
          Icons.access_time,
          size: 13,
          color: Color(0xFF8696A0),
        );
      case MessageDeliveryState.sent:
        return const Icon(
          Icons.check,
          size: 14,
          color: Color(0xFF8696A0),
        );
      case MessageDeliveryState.delivered:
        return const Icon(
          Icons.done_all,
          size: 15,
          color: Color(0xFF53BDEB),
        );
      case MessageDeliveryState.failed:
        return const Icon(
          Icons.error_outline,
          size: 14,
          color: AppTheme.statusFailed,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOutgoing = message.isOutgoing;

    final bubbleColor = isOutgoing
        ? (isDark ? AppTheme.outgoingBubbleDark : AppTheme.outgoingBubbleLight)
        : (isDark ? AppTheme.incomingBubbleDark : AppTheme.incomingBubbleLight);

    final textColor =
        isDark ? const Color(0xFFE9EDEF) : const Color(0xFF111B21);

    final timeColor =
        isDark ? const Color(0xFF8696A0) : const Color(0xFF667781);

    return Align(
      alignment: isOutgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () {
          Clipboard.setData(ClipboardData(text: message.body));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Message copied to clipboard'),
              duration: Duration(seconds: 1),
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(isOutgoing ? 14 : 2),
              bottomRight: Radius.circular(isOutgoing ? 2 : 14),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                offset: const Offset(0, 1),
                blurRadius: 1,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.body,
                style: TextStyle(
                  color: textColor,
                  fontSize: 15.5,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Formatters.formatDetailedTime(message.timestamp),
                    style: TextStyle(
                      color: timeColor,
                      fontSize: 11,
                    ),
                  ),
                  if (isOutgoing) ...[
                    const SizedBox(width: 4),
                    _buildDeliveryIndicator(),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
