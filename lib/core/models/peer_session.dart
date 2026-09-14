class PeerSession {
  final String id;
  final String peerId;
  final String connectionType; // 'direct' or 'relay'
  final DateTime connectedAt;
  final DateTime? disconnectedAt;
  final String? iceTransportState;

  const PeerSession({
    required this.id,
    required this.peerId,
    this.connectionType = 'direct',
    required this.connectedAt,
    this.disconnectedAt,
    this.iceTransportState,
  });

  bool get isRelayed => connectionType == 'relay';
  bool get isDirect => connectionType == 'direct';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'peer_id': peerId,
      'connection_type': connectionType,
      'connected_at': connectedAt.millisecondsSinceEpoch,
      'disconnected_at': disconnectedAt?.millisecondsSinceEpoch,
      'ice_transport_state': iceTransportState,
    };
  }

  factory PeerSession.fromMap(Map<String, dynamic> map) {
    return PeerSession(
      id: map['id'] as String,
      peerId: map['peer_id'] as String,
      connectionType: map['connection_type'] as String? ?? 'direct',
      connectedAt:
          DateTime.fromMillisecondsSinceEpoch(map['connected_at'] as int),
      disconnectedAt: map['disconnected_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['disconnected_at'] as int)
          : null,
      iceTransportState: map['ice_transport_state'] as String?,
    );
  }
}
