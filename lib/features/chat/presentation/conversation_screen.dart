import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/theme/app_theme.dart';
import 'package:leechat/core/utils/formatters.dart';
import 'package:leechat/features/chat/presentation/chat_provider.dart';
import 'package:leechat/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:leechat/features/chat/presentation/widgets/connection_badge.dart';
import 'package:leechat/features/chat/presentation/widgets/message_bubble.dart';
import 'package:leechat/features/connection/presentation/connection_provider.dart';
import 'package:leechat/features/connection/presentation/qr_connect_screen.dart';
import 'package:leechat/features/identity/presentation/identity_provider.dart';

class ConversationScreen extends StatefulWidget {
  final String peerId;
  final String contactName;

  const ConversationScreen({
    super.key,
    required this.peerId,
    required this.contactName,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().openConversation(widget.peerId);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 60,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _sendMessage(String text) async {
    final identityProvider = context.read<IdentityProvider>();
    final chatProvider = context.read<ChatProvider>();
    final myPeerId = identityProvider.identity?.peerId;

    if (myPeerId == null) return;

    await chatProvider.sendMessage(
      senderPeerId: myPeerId,
      recipientPeerId: widget.peerId,
      text: text,
    );

    _scrollToBottom();
  }

  void _openConnectScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QrConnectScreen(
          targetPeerId: widget.peerId,
          targetPeerName: widget.contactName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connProvider = context.watch<ConnectionProvider>();
    final chatProvider = context.watch<ChatProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Check if the current WebRTC connection matches this specific peer
    final isConnectedToThisPeer =
        connProvider.connectionState == PeerConnectionState.connected &&
            connProvider.activeConnectedPeerId == widget.peerId;

    final peerState = isConnectedToThisPeer
        ? PeerConnectionState.connected
        : (connProvider.connectionState == PeerConnectionState.connecting
            ? PeerConnectionState.connecting
            : PeerConnectionState.disconnected);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.primaryTeal.withOpacity(0.2),
              child: Text(
                widget.contactName.isNotEmpty
                    ? widget.contactName[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: AppTheme.primaryTeal,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.contactName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    Formatters.formatPeerIdShort(widget.peerId),
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? const Color(0xFF8696A0)
                          : const Color(0xFFE0E0E0),
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ConnectionBadge(
              state: peerState,
              isRelayed: connProvider.isRelayed,
              onTap: _openConnectScreen,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code),
            tooltip: 'QR P2P Connect',
            onPressed: _openConnectScreen,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: chatProvider.isLoadingMessages
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppTheme.primaryTeal))
                : chatProvider.activeMessages.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: chatProvider.activeMessages.length,
                        itemBuilder: (context, index) {
                          final message = chatProvider.activeMessages[index];
                          return MessageBubble(message: message);
                        },
                      ),
          ),
          ChatInputBar(
            connectionState: peerState,
            onSendMessage: _sendMessage,
            onConnectTapped: _openConnectScreen,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline,
              size: 48,
              color: Colors.grey.withOpacity(0.5),
            ),
            const SizedBox(height: 12),
            const Text(
              'No messages yet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text(
              'Connect via QR to establish a direct, encrypted WebRTC DataChannel.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
