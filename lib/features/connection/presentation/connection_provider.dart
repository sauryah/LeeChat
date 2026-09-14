import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/networking/signaling_payload.dart';
import 'package:leechat/features/connection/domain/connection_repository.dart';

enum SignalingWorkflowStep {
  idle,
  initiatorGeneratingOffer,
  initiatorShowingOfferQr,
  initiatorScanningAnswerQr,
  receiverScanningOfferQr,
  receiverGeneratingAnswer,
  receiverShowingAnswerQr,
  connected,
  failed,
}

class ConnectionProvider extends ChangeNotifier {
  final ConnectionRepository _connectionRepository;

  SignalingWorkflowStep _workflowStep = SignalingWorkflowStep.idle;
  SignalingPayload? _activeOfferPayload;
  SignalingPayload? _activeAnswerPayload;
  String? _statusMessage;
  String? _errorMessage;

  StreamSubscription<PeerConnectionState>? _stateSubscription;

  ConnectionProvider({required ConnectionRepository connectionRepository})
      : _connectionRepository = connectionRepository {
    _stateSubscription =
        _connectionRepository.onStateChanged.listen(_onStateChanged);
  }

  PeerConnectionState get connectionState =>
      _connectionRepository.connectionState;
  String? get activeConnectedPeerId =>
      _connectionRepository.activeConnectedPeerId;
  bool get isRelayed => _connectionRepository.isRelayed;

  SignalingWorkflowStep get workflowStep => _workflowStep;
  SignalingPayload? get activeOfferPayload => _activeOfferPayload;
  SignalingPayload? get activeAnswerPayload => _activeAnswerPayload;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;

  void _onStateChanged(PeerConnectionState state) {
    debugPrint('[ConnectionProvider] WebRTC State Changed: ${state.label}');
    if (state == PeerConnectionState.connected) {
      _workflowStep = SignalingWorkflowStep.connected;
      _statusMessage = 'Connected directly to $activeConnectedPeerId';
    } else if (state == PeerConnectionState.failed) {
      _workflowStep = SignalingWorkflowStep.failed;
      _errorMessage = 'Connection failed. Please check network/QR codes.';
    } else if (state == PeerConnectionState.disconnected &&
        _workflowStep == SignalingWorkflowStep.connected) {
      _workflowStep = SignalingWorkflowStep.idle;
      _statusMessage = 'Disconnected';
    }
    notifyListeners();
  }

  /// Initiator Step 1: Generate offer and show QR
  Future<SignalingPayload?> createOffer({
    required String localPeerId,
    String? targetPeerId,
  }) async {
    _workflowStep = SignalingWorkflowStep.initiatorGeneratingOffer;
    _errorMessage = null;
    _statusMessage = 'Gathering ICE candidates & generating offer...';
    notifyListeners();

    try {
      final offer = await _connectionRepository.initiateConnection(
        localPeerId: localPeerId,
        targetPeerId: targetPeerId,
      );
      _activeOfferPayload = offer;
      _workflowStep = SignalingWorkflowStep.initiatorShowingOfferQr;
      _statusMessage = 'Offer created. Ask peer to scan this QR code.';
      notifyListeners();
      return offer;
    } catch (e) {
      _workflowStep = SignalingWorkflowStep.failed;
      _errorMessage = 'Failed to generate offer: $e';
      notifyListeners();
      return null;
    }
  }

  /// Receiver Step 1: Accept offer and generate answer QR
  Future<SignalingPayload?> acceptOfferAndCreateAnswer({
    required String localPeerId,
    required SignalingPayload offerPayload,
  }) async {
    _workflowStep = SignalingWorkflowStep.receiverGeneratingAnswer;
    _errorMessage = null;
    _statusMessage = 'Processing offer & gathering ICE candidates...';
    notifyListeners();

    try {
      final answer = await _connectionRepository.receiveConnectionAndAnswer(
        localPeerId: localPeerId,
        offerPayload: offerPayload,
      );
      _activeAnswerPayload = answer;
      _workflowStep = SignalingWorkflowStep.receiverShowingAnswerQr;
      _statusMessage = 'Answer created. Ask initiator to scan this Answer QR.';
      notifyListeners();
      return answer;
    } catch (e) {
      _workflowStep = SignalingWorkflowStep.failed;
      _errorMessage = 'Failed to generate answer: $e';
      notifyListeners();
      return null;
    }
  }

  /// Initiator Step 2: Scan answer and complete connection
  Future<bool> completeInitiatorHandshake({
    required SignalingPayload answerPayload,
  }) async {
    _statusMessage = 'Finalizing peer connection...';
    notifyListeners();

    try {
      await _connectionRepository.completeInitiatorHandshake(
        answerPayload: answerPayload,
      );
      _statusMessage = 'Handshake submitted. Connecting DataChannel...';
      notifyListeners();
      return true;
    } catch (e) {
      _workflowStep = SignalingWorkflowStep.failed;
      _errorMessage = 'Failed to apply answer: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnect() async {
    await _connectionRepository.disconnect();
    _workflowStep = SignalingWorkflowStep.idle;
    _activeOfferPayload = null;
    _activeAnswerPayload = null;
    _statusMessage = null;
    _errorMessage = null;
    notifyListeners();
  }

  void resetWorkflow() {
    _workflowStep = SignalingWorkflowStep.idle;
    _activeOfferPayload = null;
    _activeAnswerPayload = null;
    _statusMessage = null;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _stateSubscription?.cancel();
    super.dispose();
  }
}
