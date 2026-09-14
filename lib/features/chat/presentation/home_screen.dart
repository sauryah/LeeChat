import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/models/contact.dart';
import 'package:leechat/core/theme/app_theme.dart';
import 'package:leechat/core/utils/formatters.dart';
import 'package:leechat/features/chat/presentation/chat_provider.dart';
import 'package:leechat/features/chat/presentation/conversation_screen.dart';
import 'package:leechat/features/chat/presentation/widgets/connection_badge.dart';
import 'package:leechat/features/connection/presentation/connection_provider.dart';
import 'package:leechat/features/connection/presentation/qr_connect_screen.dart';
import 'package:leechat/features/contacts/presentation/add_contact_dialog.dart';
import 'package:leechat/features/contacts/presentation/contacts_provider.dart';
import 'package:leechat/features/identity/presentation/profile_screen.dart';
import 'package:leechat/features/settings/presentation/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  void _openQrConnect() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QrConnectScreen()),
    );
  }

  void _showAddContactDialog() {
    showDialog(
      context: context,
      builder: (_) => const AddContactDialog(),
    );
  }

  void _openConversation(String peerId, String displayName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConversationScreen(
          peerId: peerId,
          contactName: displayName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connProvider = context.watch<ConnectionProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('LeeChat'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: ConnectionBadge(
              state: connProvider.connectionState,
              isRelayed: connProvider.isRelayed,
              onTap: _openQrConnect,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Connect P2P',
            onPressed: _openQrConnect,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'profile') _openProfile();
              if (value == 'settings') _openSettings();
              if (value == 'add_contact') _showAddContactDialog();
              if (value == 'connect') _openQrConnect();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline, size: 20),
                    SizedBox(width: 12),
                    Text('My Identity / QR'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'connect',
                child: Row(
                  children: [
                    Icon(Icons.wifi_tethering, size: 20),
                    SizedBox(width: 12),
                    Text('P2P QR Connect'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'add_contact',
                child: Row(
                  children: [
                    Icon(Icons.person_add_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Add Contact'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.security_outlined, size: 20),
                    SizedBox(width: 12),
                    Text('Privacy & Architecture'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryTeal,
          indicatorWeight: 3,
          labelColor: isDark ? Colors.white : Colors.white,
          unselectedLabelColor: isDark ? Colors.grey : const Color(0xFFB2DFDB),
          tabs: const [
            Tab(text: 'CHATS'),
            Tab(text: 'CONTACTS'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildChatsTab(),
          _buildContactsTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddContactDialog,
        tooltip: 'Add Contact',
        child: const Icon(Icons.person_add),
      ),
    );
  }

  Widget _buildChatsTab() {
    final chatProvider = context.watch<ChatProvider>();
    final contactsProvider = context.watch<ContactsProvider>();
    final connProvider = context.watch<ConnectionProvider>();

    if (chatProvider.isLoadingConversations) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryTeal));
    }

    final conversations = chatProvider.conversations;

    if (conversations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.chat_bubble_outline,
                size: 56,
                color: Colors.grey.withOpacity(0.5),
              ),
              const SizedBox(height: 16),
              const Text(
                'No conversations yet',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Add a contact and connect via QR to start messaging directly peer-to-peer.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _showAddContactDialog,
                style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryTeal),
                icon: const Icon(Icons.person_add),
                label: const Text('Add Contact'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      itemCount: conversations.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
      itemBuilder: (context, index) {
        final conv = conversations[index];
        final contact = contactsProvider.contacts.firstWhere(
          (c) => c.peerId == conv.peerId,
          orElse: () => Contact(
            peerId: conv.peerId,
            displayName: Formatters.formatPeerIdShort(conv.peerId),
            publicKeyHex: '',
            createdAt: conv.createdAt,
            updatedAt: conv.updatedAt,
          ),
        );

        final isConnectedToPeer =
            connProvider.connectionState == PeerConnectionState.connected &&
                connProvider.activeConnectedPeerId == conv.peerId;

        return ListTile(
          onTap: () => _openConversation(conv.peerId, contact.displayName),
          leading: Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.primaryTeal.withOpacity(0.2),
                child: Text(
                  contact.displayName.isNotEmpty
                      ? contact.displayName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: AppTheme.primaryTeal,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              if (isConnectedToPeer)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppTheme.statusConnected,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          title: Text(
            contact.displayName,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          subtitle: Text(
            conv.lastMessageBody ?? 'No messages',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: Colors.grey),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Formatters.formatTimestamp(conv.lastMessageTimestamp),
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              if (conv.unreadCount > 0) ...[
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryTeal,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${conv.unreadCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildContactsTab() {
    final contactsProvider = context.watch<ContactsProvider>();
    final connProvider = context.watch<ConnectionProvider>();

    if (contactsProvider.isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryTeal));
    }

    final contacts = contactsProvider.contacts;

    if (contacts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.contacts_outlined,
                size: 56,
                color: Colors.grey.withOpacity(0.5),
              ),
              const SizedBox(height: 16),
              const Text(
                'No contacts saved',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Scan another LeeChat user\'s QR code or add their ID manually.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _showAddContactDialog,
                style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryTeal),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scan & Add Contact'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      itemCount: contacts.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
      itemBuilder: (context, index) {
        final contact = contacts[index];
        final isConnectedToPeer =
            connProvider.connectionState == PeerConnectionState.connected &&
                connProvider.activeConnectedPeerId == contact.peerId;

        return ListTile(
          onTap: () => _openConversation(contact.peerId, contact.displayName),
          leading: CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.primaryDarkTeal.withOpacity(0.2),
            child: Text(
              contact.displayName.isNotEmpty
                  ? contact.displayName[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                color: AppTheme.primaryDarkTeal,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          title: Text(
            contact.displayName,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          subtitle: Text(
            Formatters.formatPeerIdShort(contact.peerId),
            style: const TextStyle(
                fontFamily: 'monospace', fontSize: 12, color: Colors.grey),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isConnectedToPeer)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: ConnectionBadge(
                    state: PeerConnectionState.connected,
                    compact: false,
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.chat_outlined,
                    color: AppTheme.primaryTeal),
                tooltip: 'Open Chat',
                onPressed: () =>
                    _openConversation(contact.peerId, contact.displayName),
              ),
            ],
          ),
        );
      },
    );
  }
}
