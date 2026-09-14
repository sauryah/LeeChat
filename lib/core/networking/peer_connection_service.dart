import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/models/message_envelope.dart';
import 'package:leechat/core/networking/ice_candidate_model.dart';
import 'package:leechat/core/networking/signaling_payload.dart';

abstract class IPeerConnectionService {
  PeerConnectionState get state;
  String? get activeRemotePeerId;
  bool get isRelayedConnection;
  Stream<PeerConnectionState> get onStateChanged;
  Stream<MessageEnvelope> get onEnvelopeReceived;

  Future<SignalingPayload> createOffer({
    required String localPeerId,
    String? targetPeerId,
  });

  Future<SignalingPayload> createAnswer({
    required String localPeerId,
    required SignalingPayload offerPayload,
  });

  Future<void> setAnswer({
    required SignalingPayload answerPayload,
  });

  Future<bool> sendEnvelope(MessageEnvelope envelope);

  Future<void> disconnect();
  Future<void> dispose();
}

class WebRTCPeerConnectionService implements IPeerConnectionService {
  RTCPeerConnection? _peerConnection;
  RTCDataChannel? _dataChannel;
  String? _activeRemotePeerId;
  bool _isRelayedConnection = false;
  PeerConnectionState _state = PeerConnectionState.disconnected;

  final List<RTCIceCandidate> _localCandidates = [];
  final StreamController<PeerConnectionState> _stateController =
      StreamController<PeerConnectionState>.broadcast();
  final StreamController<MessageEnvelope> _envelopeController =
      StreamController<MessageEnvelope>.broadcast();

  // Standard STUN servers for NAT traversal
  static const Map<String, dynamic> _defaultIceServers = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
    ],
    'sdpSemantics': 'unified-plan',
  };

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

  void _updateState(PeerConnectionState newState) {
    if (_state != newState) {
      _state = newState;
      _stateController.add(newState);
      debugPrint('[WebRTC] Connection state changed: ${newState.label}');
    }
  }

  Future<RTCPeerConnection> _initPeerConnection() async {
    await disconnect();
    _localCandidates.clear();
    _isRelayedConnection = false;
    _updateState(PeerConnectionState.connecting);

    final pc = await createPeerConnection(_defaultIceServers);

    pc.onIceCandidate = (candidate) {
      _localCandidates.add(candidate);
      if (candidate.candidate?.contains('typ relay') ?? false) {
        _isRelayedConnection = true;
      }
    };

    pc.onIceConnectionState = (iceState) {
      debugPrint('[WebRTC] ICE Connection State: $iceState');
      switch (iceState) {
        case RTCIceConnectionState.RTCIceConnectionStateConnected:
        case RTCIceConnectionState.RTCIceConnectionStateCompleted:
          // Will wait for DataChannel to open before marking CONNECTED
          break;
        case RTCIceConnectionState.RTCIceConnectionStateFailed:
          _updateState(PeerConnectionState.failed);
          break;
        case RTCIceConnectionState.RTCIceConnectionStateDisconnected:
        case RTCIceConnectionState.RTCIceConnectionStateClosed:
          _updateState(PeerConnectionState.disconnected);
          break;
        default:
          break;
      }
    };

    pc.onDataChannel = (channel) {
      debugPrint('[WebRTC] Remote DataChannel received: ${channel.label}');
      _setDataChannel(channel);
    };

    _peerConnection = pc;
    return pc;
  }

  void _setDataChannel(RTCDataChannel channel) {
    _dataChannel = channel;

    channel.onDataChannelState = (channelState) {
      debugPrint('[WebRTC] DataChannel state: $channelState');
      if (channelState == RTCDataChannelState.RTCDataChannelOpen) {
        _updateState(PeerConnectionState.connected);
      } else if (channelState == RTCDataChannelState.RTCDataChannelClosed) {
        _updateState(PeerConnectionState.disconnected);
      }
    };

    channel.onMessage = (data) {
      if (data.isBinary) {
        debugPrint('[WebRTC] Ignored binary message');
        return;
      }
      try {
        final text = data.text;
        final envelope = MessageEnvelope.deserialize(text);
        _envelopeController.add(envelope);
      } catch (e) {
        debugPrint('[WebRTC] Rejected malformed message: $e');
      }
    };
  }

  Future<void> _gatherIceCandidates(RTCPeerConnection pc,
      {int timeoutMs = 2500}) async {
    if (pc.iceGatheringState ==
        RTCIceGatheringState.RTCIceGatheringStateComplete) {
      return;
    }

    final completer = Completer<void>();
    pc.onIceGatheringState = (state) {
      if (state == RTCIceGatheringState.RTCIceGatheringStateComplete) {
        if (!completer.isCompleted) completer.complete();
      }
    };

    // Also timeout if STUN candidate gathering takes too long
    Future.delayed(Duration(milliseconds: timeoutMs), () {
      if (!completer.isCompleted) completer.complete();
    });

    await completer.future;
  }

  @override
  Future<SignalingPayload> createOffer({
    required String localPeerId,
    String? targetPeerId,
  }) async {
    _activeRemotePeerId = targetPeerId;
    final pc = await _initPeerConnection();

    final dcInit = RTCDataChannelInit()
      ..ordered = true
      ..maxRetransmits = 30;

    final dc = await pc.createDataChannel('leechat_data', dcInit);
    _setDataChannel(dc);

    final offer = await pc.createOffer(
        {'offerToReceiveAudio': false, 'offerToReceiveVideo': false});
    await pc.setLocalDescription(offer);

    await _gatherIceCandidates(pc);

    final localDesc = await pc.getLocalDescription();
    final candidatesData = _localCandidates
        .where((c) => c.candidate != null)
        .map((c) => IceCandidateData(
              candidate: c.candidate!,
              sdpMid: c.sdpMid,
              sdpMLineIndex: c.sdpMLineIndex,
            ))
        .toList();

    return SignalingPayload(
      type: SignalingType.offer,
      senderPeerId: localPeerId,
      targetPeerId: targetPeerId,
      sdp: localDesc?.sdp ?? offer.sdp ?? '',
      candidates: candidatesData,
    );
  }

  @override
  Future<SignalingPayload> createAnswer({
    required String localPeerId,
    required SignalingPayload offerPayload,
  }) async {
    _activeRemotePeerId = offerPayload.senderPeerId;
    final pc = await _initPeerConnection();

    final remoteOffer = RTCSessionDescription(offerPayload.sdp, 'offer');
    await pc.setRemoteDescription(remoteOffer);

    for (final c in offerPayload.candidates) {
      final candidate = RTCIceCandidate(c.candidate, c.sdpMid, c.sdpMLineIndex);
      await pc.addCandidate(candidate);
    }

    final answer = await pc.createAnswer();
    await pc.setLocalDescription(answer);

    await _gatherIceCandidates(pc);

    final localDesc = await pc.getLocalDescription();
    final candidatesData = _localCandidates
        .where((c) => c.candidate != null)
        .map((c) => IceCandidateData(
              candidate: c.candidate!,
              sdpMid: c.sdpMid,
              sdpMLineIndex: c.sdpMLineIndex,
            ))
        .toList();

    return SignalingPayload(
      type: SignalingType.answer,
      senderPeerId: localPeerId,
      targetPeerId: offerPayload.senderPeerId,
      sdp: localDesc?.sdp ?? answer.sdp ?? '',
      candidates: candidatesData,
    );
  }

  @override
  Future<void> setAnswer({
    required SignalingPayload answerPayload,
  }) async {
    if (_peerConnection == null) {
      throw StateError('Cannot set answer without an active offer');
    }
    _activeRemotePeerId = answerPayload.senderPeerId;
    final remoteAnswer = RTCSessionDescription(answerPayload.sdp, 'answer');
    await _peerConnection!.setRemoteDescription(remoteAnswer);

    for (final c in answerPayload.candidates) {
      final candidate = RTCIceCandidate(c.candidate, c.sdpMid, c.sdpMLineIndex);
      await _peerConnection!.addCandidate(candidate);
    }
  }

  @override
  Future<bool> sendEnvelope(MessageEnvelope envelope) async {
    if (_dataChannel == null || _state != PeerConnectionState.connected) {
      debugPrint('[WebRTC] Cannot send envelope: DataChannel not connected');
      return false;
    }
    try {
      final serialized = envelope.serialize();
      await _dataChannel!.send(RTCDataChannelMessage(serialized));
      return true;
    } catch (e) {
      debugPrint('[WebRTC] Error sending envelope: $e');
      return false;
    }
  }

  @override
  Future<void> disconnect() async {
    _updateState(PeerConnectionState.disconnected);
    try {
      await _dataChannel?.close();
      _dataChannel = null;
      await _peerConnection?.close();
      _peerConnection = null;
    } catch (e) {
      debugPrint('[WebRTC] Error during disconnect: $e');
    }
    _activeRemotePeerId = null;
    _isRelayedConnection = false;
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _stateController.close();
    await _envelopeController.close();
  }
}
