enum PeerConnectionState {
  disconnected,
  connecting,
  connected,
  failed;

  String get label {
    switch (this) {
      case PeerConnectionState.disconnected:
        return 'DISCONNECTED';
      case PeerConnectionState.connecting:
        return 'CONNECTING';
      case PeerConnectionState.connected:
        return 'CONNECTED';
      case PeerConnectionState.failed:
        return 'FAILED';
    }
  }

  bool get isConnected => this == PeerConnectionState.connected;
  bool get isConnecting => this == PeerConnectionState.connecting;
  bool get isDisconnected => this == PeerConnectionState.disconnected;
  bool get isFailed => this == PeerConnectionState.failed;
}
