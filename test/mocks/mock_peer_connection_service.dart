import 'dart:async';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/models/message_envelope.dart';
import 'package:leechat/core/networking/ice_candidate_model.dart';
import 'package:leechat/core/networking/peer_connection_service.dart';
import 'package:leechat/core/networking/signaling_payload.dart';

class MockPeerConnectionService implements IPeerConnectionService {
  PeerConnectionState _state = PeerConnectionState.disconnected;
  String? _activeRemotePeerId;
  bool _isRelayedConnection = false;

  final StreamController<PeerConnectionState> _stateController =
      StreamController<PeerConnectionState>.broadcast();
  final StreamController<MessageEnvelope> _envelopeController =
      StreamController<MessageEnvelope>.broadcast();

  final List<MessageEnvelope> sentEnvelopes = [];
  bool autoAcknowledgeMessages = true;
  bool shouldFailSending = false;

  @override
  PeerConnectionState get state => _state;

  @override
  String? get activeRemotePeerId => _activeRemotePeerId;

  @override
  bool get isRelayedConnection => _isRelayedConnection;

  @override
  Stream<PeerConnectionState> get onStateChanged => _stateController.stream;

  @override
  Stream<MessageEnvelope> get onEnvelopeReceived => _envelopeController.stream;

  void setState(PeerConnectionState newState,
      {String? remotePeerId, bool isRelayed = false}) {
    _state = newState;
    _activeRemotePeerId = remotePeerId;
    _isRelayedConnection = isRelayed;
    _stateController.add(newState);
  }

  void simulateIncomingEnvelope(MessageEnvelope envelope) {
    _envelopeController.add(envelope);
  }

  @override
  Future<SignalingPayload> createOffer({
    required String localPeerId,
    String? targetPeerId,
  }) async {
    _activeRemotePeerId = targetPeerId;
    setState(PeerConnectionState.connecting, remotePeerId: targetPeerId);
    return SignalingPayload(
      type: SignalingType.offer,
      senderPeerId: localPeerId,
      targetPeerId: targetPeerId,
      sdp:
          'v=0\r\no=- 123456 2 IN IP4 127.0.0.1\r\ns=-\r\nt=0 0\r\na=sendrecv\r\n',
      candidates: [
        const IceCandidateData(
          candidate: 'candidate:1 1 UDP 2130706431 127.0.0.1 50000 typ host',
          sdpMid: '0',
          sdpMLineIndex: 0,
        ),
      ],
    );
  }

  @override
  Future<SignalingPayload> createAnswer({
    required String localPeerId,
    required SignalingPayload offerPayload,
  }) async {
    _activeRemotePeerId = offerPayload.senderPeerId;
    setState(PeerConnectionState.connecting,
        remotePeerId: offerPayload.senderPeerId);
    return SignalingPayload(
      type: SignalingType.answer,
      senderPeerId: localPeerId,
      targetPeerId: offerPayload.senderPeerId,
      sdp:
          'v=0\r\no=- 654321 2 IN IP4 127.0.0.1\r\ns=-\r\nt=0 0\r\na=sendrecv\r\n',
      candidates: [
        const IceCandidateData(
          candidate: 'candidate:2 1 UDP 2130706431 127.0.0.1 50001 typ host',
          sdpMid: '0',
          sdpMLineIndex: 0,
        ),
      ],
    );
  }

  @override
  Future<void> setAnswer({
    required SignalingPayload answerPayload,
  }) async {
    _activeRemotePeerId = answerPayload.senderPeerId;
    setState(PeerConnectionState.connected,
        remotePeerId: answerPayload.senderPeerId);
  }

  @override
  Future<bool> sendEnvelope(MessageEnvelope envelope) async {
    if (shouldFailSending || _state != PeerConnectionState.connected) {
      return false;
    }
    sentEnvelopes.add(envelope);

    if (envelope.type == EnvelopeType.message && autoAcknowledgeMessages) {
      // Simulate remote peer replying with ACK after short delay
      Future.microtask(() {
        simulateIncomingEnvelope(
          MessageEnvelope.acknowledgement(
            messageId: envelope.id,
            from: envelope.to,
            to: envelope.from,
          ),
        );
      });
    }

    return true;
  }

  @override
  Future<void> disconnect() async {
    setState(PeerConnectionState.disconnected);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _stateController.close();
    await _envelopeController.close();
  }
}
