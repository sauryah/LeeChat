import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/models/message_envelope.dart';
import 'package:leechat/core/models/peer_session.dart';
import 'package:leechat/core/networking/signaling_payload.dart';

abstract class ConnectionRepository {
  PeerConnectionState get connectionState;
  String? get activeConnectedPeerId;
  bool get isRelayed;
  Stream<PeerConnectionState> get onStateChanged;
  Stream<MessageEnvelope> get onEnvelopeReceived;

  Future<SignalingPayload> initiateConnection({
    required String localPeerId,
    String? targetPeerId,
  });

  Future<SignalingPayload> receiveConnectionAndAnswer({
    required String localPeerId,
    required SignalingPayload offerPayload,
  });

  Future<void> completeInitiatorHandshake({
    required SignalingPayload answerPayload,
  });

  Future<bool> sendEnvelope(MessageEnvelope envelope);

  Future<void> disconnect();
  Future<List<PeerSession>> getSessionsForPeer(String peerId);
}
