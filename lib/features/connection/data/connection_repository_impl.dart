import 'package:leechat/core/database/app_database.dart';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/models/message_envelope.dart';
import 'package:leechat/core/models/peer_session.dart';
import 'package:leechat/core/networking/peer_connection_service.dart';
import 'package:leechat/core/networking/signaling_payload.dart';
import 'package:leechat/features/connection/domain/connection_repository.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class ConnectionRepositoryImpl implements ConnectionRepository {
  final IPeerConnectionService _peerConnectionService;
  final AppDatabase _database;
  final Uuid _uuid = const Uuid();
  String? _currentSessionId;

  ConnectionRepositoryImpl({
    required IPeerConnectionService peerConnectionService,
    required AppDatabase database,
  })  : _peerConnectionService = peerConnectionService,
        _database = database {
    _peerConnectionService.onStateChanged.listen(_handleStateChange);
  }

  void _handleStateChange(PeerConnectionState state) async {
    if (state == PeerConnectionState.connected) {
      final peerId = _peerConnectionService.activeRemotePeerId;
      if (peerId != null) {
        _currentSessionId = _uuid.v4();
        final session = PeerSession(
          id: _currentSessionId!,
          peerId: peerId,
          connectionType:
              _peerConnectionService.isRelayedConnection ? 'relay' : 'direct',
          connectedAt: DateTime.now(),
        );
        final db = await _database.database;
        await db.insert('peer_sessions', session.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    } else if (state == PeerConnectionState.disconnected &&
        _currentSessionId != null) {
      final db = await _database.database;
      await db.update(
        'peer_sessions',
        {'disconnected_at': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [_currentSessionId],
      );
      _currentSessionId = null;
    }
  }

  @override
  PeerConnectionState get connectionState => _peerConnectionService.state;

  @override
  String? get activeConnectedPeerId =>
      _peerConnectionService.activeRemotePeerId;

  @override
  bool get isRelayed => _peerConnectionService.isRelayedConnection;

  @override
  Stream<PeerConnectionState> get onStateChanged =>
      _peerConnectionService.onStateChanged;

  @override
  Stream<MessageEnvelope> get onEnvelopeReceived =>
      _peerConnectionService.onEnvelopeReceived;

  @override
  Future<SignalingPayload> initiateConnection({
    required String localPeerId,
    String? targetPeerId,
  }) async {
    return _peerConnectionService.createOffer(
      localPeerId: localPeerId,
      targetPeerId: targetPeerId,
    );
  }

  @override
  Future<SignalingPayload> receiveConnectionAndAnswer({
    required String localPeerId,
    required SignalingPayload offerPayload,
  }) async {
    return _peerConnectionService.createAnswer(
      localPeerId: localPeerId,
      offerPayload: offerPayload,
    );
  }

  @override
  Future<void> completeInitiatorHandshake({
    required SignalingPayload answerPayload,
  }) async {
    await _peerConnectionService.setAnswer(answerPayload: answerPayload);
  }

  @override
  Future<bool> sendEnvelope(MessageEnvelope envelope) async {
    return _peerConnectionService.sendEnvelope(envelope);
  }

  @override
  Future<void> disconnect() async {
    await _peerConnectionService.disconnect();
  }

  @override
  Future<List<PeerSession>> getSessionsForPeer(String peerId) async {
    final db = await _database.database;
    final results = await db.query(
      'peer_sessions',
      where: 'peer_id = ?',
      whereArgs: [peerId],
      orderBy: 'connected_at DESC',
    );
    return results.map((r) => PeerSession.fromMap(r)).toList();
  }
}
