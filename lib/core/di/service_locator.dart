import 'package:leechat/core/crypto/crypto_service.dart';
import 'package:leechat/core/database/app_database.dart';
import 'package:leechat/core/networking/peer_connection_service.dart';
import 'package:leechat/features/chat/data/chat_repository_impl.dart';
import 'package:leechat/features/chat/domain/chat_repository.dart';
import 'package:leechat/features/connection/data/connection_repository_impl.dart';
import 'package:leechat/features/connection/domain/connection_repository.dart';
import 'package:leechat/features/contacts/data/contact_repository_impl.dart';
import 'package:leechat/features/contacts/domain/contact_repository.dart';
import 'package:leechat/features/identity/data/identity_repository_impl.dart';
import 'package:leechat/features/identity/data/secure_identity_storage.dart';
import 'package:leechat/features/identity/domain/identity_repository.dart';

class ServiceLocator {
  static final ServiceLocator _instance = ServiceLocator._internal();
  factory ServiceLocator() => _instance;
  ServiceLocator._internal();

  late final AppDatabase database;
  late final ICryptoService cryptoService;
  late final ISecureIdentityStorage secureStorage;
  late final IdentityRepository identityRepository;
  late final ContactRepository contactRepository;
  late final IPeerConnectionService peerConnectionService;
  late final ConnectionRepository connectionRepository;
  late final ChatRepository chatRepository;

  Future<void> initialize({
    AppDatabase? customDatabase,
    ICryptoService? customCryptoService,
    ISecureIdentityStorage? customSecureStorage,
    IPeerConnectionService? customPeerConnectionService,
  }) async {
    database = customDatabase ?? AppDatabase();
    cryptoService = customCryptoService ?? CryptoService();
    secureStorage = customSecureStorage ?? SecureIdentityStorage();

    identityRepository = IdentityRepositoryImpl(
      database: database,
      cryptoService: cryptoService,
      secureStorage: secureStorage,
    );

    contactRepository = ContactRepositoryImpl(
      database: database,
    );

    peerConnectionService =
        customPeerConnectionService ?? WebRTCPeerConnectionService();

    connectionRepository = ConnectionRepositoryImpl(
      peerConnectionService: peerConnectionService,
      database: database,
    );

    chatRepository = ChatRepositoryImpl(
      database: database,
      connectionRepository: connectionRepository,
      cryptoService: cryptoService,
      identityRepository: identityRepository,
    );

    // Initialize or load identity
    final identity = await identityRepository.createOrLoadIdentity(
      displayName: 'LeeChat User',
    );

    // Start listening to incoming data channel envelopes
    await chatRepository.handleIncomingEnvelope(
      localPeerId: identity.peerId,
    );
  }
}
