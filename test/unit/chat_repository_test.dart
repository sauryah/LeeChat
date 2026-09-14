import 'package:flutter_test/flutter_test.dart';
import 'package:leechat/core/crypto/crypto_service.dart';
import 'package:leechat/core/database/app_database.dart';
import 'package:leechat/core/models/chat_message.dart';
import 'package:leechat/core/models/connection_state.dart';
import 'package:leechat/core/models/message_envelope.dart';
import 'package:leechat/features/chat/data/chat_repository_impl.dart';
import 'package:leechat/features/connection/data/connection_repository_impl.dart';
import 'package:leechat/features/identity/data/identity_repository_impl.dart';
import 'package:leechat/features/identity/data/secure_identity_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';
import '../mocks/mock_peer_connection_service.dart';
import '../mocks/test_sqlite_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupTestSqlite();

  late AppDatabase appDatabase;
  late CryptoService cryptoService;
  late InMemorySecureIdentityStorage secureStorage;
  late IdentityRepositoryImpl localIdentityRepo;
  late MockPeerConnectionService mockPeerService;
  late ConnectionRepositoryImpl connectionRepository;
  late ChatRepositoryImpl chatRepository;

  const uuid = Uuid();

  setUp(() async {
    appDatabase = AppDatabase(customFactory: testDatabaseFactory);
    await appDatabase.initDatabase(inMemoryPath: inMemoryDatabasePath);

    cryptoService = CryptoService();
    secureStorage = InMemorySecureIdentityStorage();
    localIdentityRepo = IdentityRepositoryImpl(
      database: appDatabase,
      cryptoService: cryptoService,
      secureStorage: secureStorage,
    );

    final localIdentity = await localIdentityRepo.createOrLoadIdentity(
      displayName: 'Alice (Local)',
    );

    mockPeerService = MockPeerConnectionService();
    connectionRepository = ConnectionRepositoryImpl(
      peerConnectionService: mockPeerService,
      database: appDatabase,
    );

    chatRepository = ChatRepositoryImpl(
      database: appDatabase,
      connectionRepository: connectionRepository,
      cryptoService: cryptoService,
      identityRepository: localIdentityRepo,
    );

    await chatRepository.handleIncomingEnvelope(localPeerId: localIdentity.peerId);
  });

  tearDown(() async {
    await appDatabase.close();
  });

  group('Chat Repository & Reliability Protocol', () {
    test(
        'Sending text message signs envelope and updates state to sent then delivered via ACK',
        () async {
      final localIdentity = (await localIdentityRepo.getIdentity())!;
      final remoteKeyPair = await cryptoService.generateIdentityKeyPair();
      final remotePeerId = remoteKeyPair.peerId;

      mockPeerService.setState(
        PeerConnectionState.connected,
        remotePeerId: remotePeerId,
      );
      mockPeerService.autoAcknowledgeMessages = true;

      final message = await chatRepository.sendTextMessage(
        senderPeerId: localIdentity.peerId,
        recipientPeerId: remotePeerId,
        text: 'Hello peer!',
      );

      expect(message.body, equals('Hello peer!'));
      expect(message.direction, equals(MessageDirection.outgoing));
      expect(mockPeerService.sentEnvelopes.length, equals(1));

      final sentEnvelope = mockPeerService.sentEnvelopes.first;
      expect(sentEnvelope.messageText, equals('Hello peer!'));
      expect(sentEnvelope.isSigned, isTrue);
      expect(sentEnvelope.publicKey, equals(localIdentity.publicKeyHex));

      // Verify cryptographic signature on the envelope
      final isValidSig = await cryptoService.verify(
        message: sentEnvelope.canonicalSigningBytes,
        signature: cryptoService.hexToBytes(sentEnvelope.signature!),
        publicKeyBytes: cryptoService.hexToBytes(sentEnvelope.publicKey!),
      );
      expect(isValidSig, isTrue);

      // Wait for simulated ACK processing
      await Future.delayed(const Duration(milliseconds: 50));

      final persistedMessage = await chatRepository.getMessageById(message.id);
      expect(persistedMessage, isNotNull);
      expect(persistedMessage!.deliveryState,
          equals(MessageDeliveryState.delivered));
    });

    test(
        'Incoming signed message saves to database and sends automatic signed ACK back to sender',
        () async {
      final localIdentity = (await localIdentityRepo.getIdentity())!;
      final remoteKeyPair = await cryptoService.generateIdentityKeyPair();
      final remotePeerId = remoteKeyPair.peerId;

      mockPeerService.setState(
        PeerConnectionState.connected,
        remotePeerId: remotePeerId,
      );

      final msgId = uuid.v4();
      var envelope = MessageEnvelope.textMessage(
        id: msgId,
        from: remotePeerId,
        to: localIdentity.peerId,
        text: 'Direct message from remote!',
      );

      final sigBytes = await cryptoService.sign(
        envelope.canonicalSigningBytes,
        remoteKeyPair,
      );
      envelope = envelope.copyWith(
        publicKey: remoteKeyPair.publicKeyHex,
        signature: cryptoService.bytesToHex(sigBytes),
      );

      mockPeerService.simulateIncomingEnvelope(envelope);

      await Future.delayed(const Duration(milliseconds: 50));

      // 1. Check signed ACK was sent back
      expect(
          mockPeerService.sentEnvelopes
              .any((e) => e.type == EnvelopeType.ack && e.id == msgId),
          isTrue);

      final ack = mockPeerService.sentEnvelopes
          .firstWhere((e) => e.type == EnvelopeType.ack && e.id == msgId);
      expect(ack.isSigned, isTrue);

      // 2. Check message persisted in DB
      final savedMessage = await chatRepository.getMessageById(msgId);
      expect(savedMessage, isNotNull);
      expect(savedMessage!.body, equals('Direct message from remote!'));
      expect(savedMessage.direction, equals(MessageDirection.incoming));
      expect(
          savedMessage.deliveryState, equals(MessageDeliveryState.delivered));

      // 3. Check conversation was created
      final conv = await chatRepository.getConversation(remotePeerId);
      expect(conv, isNotNull);
      expect(conv!.lastMessageBody, equals('Direct message from remote!'));
      expect(conv.unreadCount, equals(1));
    });

    test('Incoming unsigned or forged message is rejected and not saved in database',
        () async {
      final localIdentity = (await localIdentityRepo.getIdentity())!;
      final remoteKeyPair = await cryptoService.generateIdentityKeyPair();
      final attackerKeyPair = await cryptoService.generateIdentityKeyPair();

      mockPeerService.setState(
        PeerConnectionState.connected,
        remotePeerId: remoteKeyPair.peerId,
      );

      // 1. Completely unsigned message
      final msgId1 = uuid.v4();
      final unsignedEnvelope = MessageEnvelope.textMessage(
        id: msgId1,
        from: remoteKeyPair.peerId,
        to: localIdentity.peerId,
        text: 'Unsigned spoofed message',
      );

      mockPeerService.simulateIncomingEnvelope(unsignedEnvelope);
      await Future.delayed(const Duration(milliseconds: 50));

      final saved1 = await chatRepository.getMessageById(msgId1);
      expect(saved1, isNull);

      // 2. Forged "from" field with attacker key signature
      final msgId2 = uuid.v4();
      var forgedEnvelope = MessageEnvelope.textMessage(
        id: msgId2,
        from: remoteKeyPair.peerId, // Victim ID in "from"
        to: localIdentity.peerId,
        text: 'Forged sender message',
      );
      final attackerSig = await cryptoService.sign(
        forgedEnvelope.canonicalSigningBytes,
        attackerKeyPair,
      );
      forgedEnvelope = forgedEnvelope.copyWith(
        publicKey: attackerKeyPair.publicKeyHex,
        signature: cryptoService.bytesToHex(attackerSig),
      );

      mockPeerService.simulateIncomingEnvelope(forgedEnvelope);
      await Future.delayed(const Duration(milliseconds: 50));

      final saved2 = await chatRepository.getMessageById(msgId2);
      expect(saved2, isNull);
    });

    test('Duplicate incoming message is ignored and not duplicated in database',
        () async {
      final localIdentity = (await localIdentityRepo.getIdentity())!;
      final remoteKeyPair = await cryptoService.generateIdentityKeyPair();
      final remotePeerId = remoteKeyPair.peerId;

      mockPeerService.setState(
        PeerConnectionState.connected,
        remotePeerId: remotePeerId,
      );

      final msgId = uuid.v4();
      var envelope = MessageEnvelope.textMessage(
        id: msgId,
        from: remotePeerId,
        to: localIdentity.peerId,
        text: 'First arrival',
      );
      final sigBytes = await cryptoService.sign(
        envelope.canonicalSigningBytes,
        remoteKeyPair,
      );
      envelope = envelope.copyWith(
        publicKey: remoteKeyPair.publicKeyHex,
        signature: cryptoService.bytesToHex(sigBytes),
      );

      // Send first time
      mockPeerService.simulateIncomingEnvelope(envelope);
      await Future.delayed(const Duration(milliseconds: 50));

      // Send duplicate
      mockPeerService.simulateIncomingEnvelope(envelope);
      await Future.delayed(const Duration(milliseconds: 50));

      final messages =
          await chatRepository.getMessagesForConversation(remotePeerId);
      expect(messages.length, equals(1));
    });

    test('Marking conversation as read resets unread count to 0', () async {
      final localIdentity = (await localIdentityRepo.getIdentity())!;
      final remoteKeyPair = await cryptoService.generateIdentityKeyPair();
      final remotePeerId = remoteKeyPair.peerId;

      mockPeerService.setState(
        PeerConnectionState.connected,
        remotePeerId: remotePeerId,
      );

      final msgId = uuid.v4();
      var envelope = MessageEnvelope.textMessage(
        id: msgId,
        from: remotePeerId,
        to: localIdentity.peerId,
        text: 'Unread message',
      );
      final sigBytes = await cryptoService.sign(
        envelope.canonicalSigningBytes,
        remoteKeyPair,
      );
      envelope = envelope.copyWith(
        publicKey: remoteKeyPair.publicKeyHex,
        signature: cryptoService.bytesToHex(sigBytes),
      );

      mockPeerService.simulateIncomingEnvelope(envelope);
      await Future.delayed(const Duration(milliseconds: 50));

      var conv = await chatRepository.getConversation(remotePeerId);
      expect(conv!.unreadCount, equals(1));

      await chatRepository.markConversationAsRead(remotePeerId);

      conv = await chatRepository.getConversation(remotePeerId);
      expect(conv!.unreadCount, equals(0));
    });
  });
}
