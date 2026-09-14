import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:leechat/core/theme/app_theme.dart';
import 'package:leechat/core/utils/formatters.dart';
import 'package:leechat/features/identity/presentation/identity_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final identityProvider = context.watch<IdentityProvider>();
    final identity = identityProvider.identity;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy & Architecture'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Architecture Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.hub_outlined, color: AppTheme.primaryTeal),
                      SizedBox(width: 8),
                      Text(
                        'Direct Peer-to-Peer Architecture',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'LeeChat does NOT have a central messaging server. '
                    'Messages are exchanged directly between devices over WebRTC DataChannels '
                    'using transport-level DTLS encryption.',
                    style: TextStyle(fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryTeal.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Device A  ⟷  Encrypted WebRTC DataChannel (DTLS/SCTP)  ⟷  Device B',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryDarkTeal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // NAT Traversal Card
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.public, color: AppTheme.primaryTeal),
                      SizedBox(width: 8),
                      Text(
                        'NAT Traversal & Signaling',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    '• STUN Servers: Used exclusively to discover external IP/ports for direct P2P NAT punch-through.\n'
                    '• QR Signaling: Out-of-band handshake eliminates the need for central signaling infrastructure in MVP.\n'
                    '• TURN Relay: Supported as a fallback when symmetric NATs prevent direct connection (clearly marked).',
                    style: TextStyle(fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Security & Storage Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lock_outline, color: AppTheme.primaryTeal),
                      SizedBox(width: 8),
                      Text(
                        'Local Storage & Security',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '• Private Key: Stored in hardware-backed Android KeyStore / iOS Keychain.\n'
                    '• Chats & Contacts: Persisted locally on-device in SQLite.\n'
                    '• Zero Cloud Retention: No cloud backups, no message logging on external servers.',
                    style: TextStyle(fontSize: 13, height: 1.4),
                  ),
                  if (identity != null) ...[
                    const Divider(height: 20),
                    Text(
                      'My Peer ID: ${Formatters.formatPeerIdShort(identity.peerId)}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Current Limitations Card
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: AppTheme.statusConnecting),
                      SizedBox(width: 8),
                      Text(
                        'MVP Scope & Limitations',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    '1. Both peers must be online and complete the QR handshake to exchange messages.\n'
                    '2. Offline store-and-forward messaging is not part of this MVP.\n'
                    '3. Background connectivity is subject to OS power-saving restrictions.',
                    style: TextStyle(
                        fontSize: 13, height: 1.4, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
