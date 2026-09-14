import 'package:flutter_test/flutter_test.dart';
import 'package:leechat/core/database/app_database.dart';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/networking/signaling_payload.dart';
import 'package:leechat/features/connection/data/connection_repository_impl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../mocks/mock_peer_connection_service.dart';
import '../mocks/test_sqlite_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupTestSqlite();

  late AppDatabase appDatabase;
  late MockPeerConnectionService mockPeerService;
  late ConnectionRepositoryImpl connectionRepository;

  const localPeerId = 'lee_0123456789abcdef0123456789abcdef';
  const remotePeerId = 'lee_fedcba9876543210fedcba9876543210';

  setUp(() async {
    appDatabase = AppDatabase(customFactory: testDatabaseFactory);
    await appDatabase.initDatabase(inMemoryPath: inMemoryDatabasePath);

    mockPeerService = MockPeerConnectionService();
    connectionRepository = ConnectionRepositoryImpl(
      peerConnectionService: mockPeerService,
      database: appDatabase,
    );
  });

  tearDown(() async {
    await appDatabase.close();
  });

  group('Connection Signaling & Session Logging', () {
    test('Initiator generates offer with ICE candidates', () async {
      final offer = await connectionRepository.initiateConnection(
        localPeerId: localPeerId,
        targetPeerId: remotePeerId,
      );

      expect(offer.type, equals(SignalingType.offer));
      expect(offer.senderPeerId, equals(localPeerId));
      expect(offer.targetPeerId, equals(remotePeerId));
      expect(offer.candidates.isNotEmpty, isTrue);
    });

    test('Receiver processes offer and generates answer', () async {
      final offer = await connectionRepository.initiateConnection(
        localPeerId: localPeerId,
        targetPeerId: remotePeerId,
      );

      final answer = await connectionRepository.receiveConnectionAndAnswer(
        localPeerId: remotePeerId,
        offerPayload: offer,
      );

      expect(answer.type, equals(SignalingType.answer));
      expect(answer.senderPeerId, equals(remotePeerId));
      expect(answer.targetPeerId, equals(localPeerId));
      expect(answer.candidates.isNotEmpty, isTrue);
    });

    test(
        'Completing handshake sets state to connected and logs session to SQLite',
        () async {
      final offer = await connectionRepository.initiateConnection(
        localPeerId: localPeerId,
        targetPeerId: remotePeerId,
      );

      final answer = await connectionRepository.receiveConnectionAndAnswer(
        localPeerId: remotePeerId,
        offerPayload: offer,
      );

      await connectionRepository.completeInitiatorHandshake(
          answerPayload: answer);

      expect(connectionRepository.connectionState,
          equals(PeerConnectionState.connected));

      await Future.delayed(const Duration(milliseconds: 50));

      final sessions =
          await connectionRepository.getSessionsForPeer(remotePeerId);
      expect(sessions.isNotEmpty, isTrue);
      expect(sessions.first.peerId, equals(remotePeerId));
      expect(sessions.first.connectionType, equals('direct'));
    });
  });
}
