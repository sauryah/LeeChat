import 'package:flutter/material.dart';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/theme/app_theme.dart';

class ConnectionBadge extends StatelessWidget {
  final PeerConnectionState state;
  final bool isRelayed;
  final VoidCallback? onTap;
  final bool compact;

  const ConnectionBadge({
    super.key,
    required this.state,
    this.isRelayed = false,
    this.onTap,
    this.compact = false,
  });

  Color get _statusColor {
    switch (state) {
      case PeerConnectionState.connected:
        return AppTheme.statusConnected;
      case PeerConnectionState.connecting:
        return AppTheme.statusConnecting;
      case PeerConnectionState.disconnected:
        return AppTheme.statusDisconnected;
      case PeerConnectionState.failed:
        return AppTheme.statusFailed;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: _statusColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: _statusColor.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _statusColor.withOpacity(0.4), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: _statusColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              state.label,
              style: TextStyle(
                color: _statusColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            if (isRelayed && state == PeerConnectionState.connected) ...[
              const SizedBox(width: 4),
              const Icon(Icons.alt_route,
                  size: 12, color: AppTheme.statusConnecting),
            ],
          ],
        ),
      ),
    );
  }
}
