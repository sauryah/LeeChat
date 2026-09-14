import 'package:leechat/core/crypto/crypto_service.dart';
import 'package:leechat/core/crypto/identity_keypair.dart';
import 'package:leechat/core/database/app_database.dart';
import 'package:leechat/core/models/user_identity.dart';
import 'package:leechat/features/identity/data/secure_identity_storage.dart';
import 'package:leechat/features/identity/domain/identity_repository.dart';
import 'package:sqflite/sqflite.dart';

class IdentityRepositoryImpl implements IdentityRepository {
  final AppDatabase _database;
  final ICryptoService _cryptoService;
  final ISecureIdentityStorage _secureStorage;

  UserIdentity? _cachedIdentity;
  IdentityKeyPair? _cachedKeyPair;

  IdentityRepositoryImpl({
    required AppDatabase database,
    required ICryptoService cryptoService,
    required ISecureIdentityStorage secureStorage,
  })  : _database = database,
        _cryptoService = cryptoService,
        _secureStorage = secureStorage;

  @override
  Future<bool> hasIdentity() async {
    final db = await _database.database;
    final results = await db.query('user_identities', limit: 1);
    final seed = await _secureStorage.readPrivateSeedHex();
    return results.isNotEmpty && seed != null;
  }

  @override
  Future<UserIdentity?> getIdentity() async {
    if (_cachedIdentity != null) return _cachedIdentity;

    final db = await _database.database;
    final results = await db.query('user_identities', limit: 1);
    if (results.isEmpty) return null;

    _cachedIdentity = UserIdentity.fromMap(results.first);
    return _cachedIdentity;
  }

  @override
  Future<IdentityKeyPair?> getKeyPair() async {
    if (_cachedKeyPair != null) return _cachedKeyPair;

    final seedHex = await _secureStorage.readPrivateSeedHex();
    if (seedHex == null) return null;

    final keyPair = await _cryptoService.restoreIdentityFromHex(seedHex);
    _cachedKeyPair = keyPair;
    return keyPair;
  }

  @override
  Future<UserIdentity> createOrLoadIdentity(
      {String displayName = 'Anonymous'}) async {
    final existing = await getIdentity();
    final existingKeyPair = await getKeyPair();

    if (existing != null && existingKeyPair != null) {
      return existing;
    }

    // Generate fresh cryptographic identity
    final keyPair = await _cryptoService.generateIdentityKeyPair();
    await _secureStorage.savePrivateSeedHex(keyPair.privateSeedHex);

    final now = DateTime.now();
    final newIdentity = UserIdentity(
      peerId: keyPair.peerId,
      displayName: displayName,
      publicKeyHex: keyPair.publicKeyHex,
      createdAt: now,
    );

    final db = await _database.database;
    await db.insert(
      'user_identities',
      newIdentity.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    _cachedIdentity = newIdentity;
    _cachedKeyPair = keyPair;
    return newIdentity;
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    final identity = await getIdentity();
    if (identity == null) return;

    final updated = identity.copyWith(displayName: displayName);
    final db = await _database.database;
    await db.update(
      'user_identities',
      {'display_name': displayName},
      where: 'peer_id = ?',
      whereArgs: [identity.peerId],
    );

    _cachedIdentity = updated;
  }
}
