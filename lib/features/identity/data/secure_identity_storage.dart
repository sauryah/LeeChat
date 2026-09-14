import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class ISecureIdentityStorage {
  Future<String?> readPrivateSeedHex();
  Future<void> savePrivateSeedHex(String seedHex);
  Future<void> clear();
}

class SecureIdentityStorage implements ISecureIdentityStorage {
  static const String _keySeed = 'leechat_private_seed_hex';
  final FlutterSecureStorage _storage;

  SecureIdentityStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
              ),
            );

  @override
  Future<String?> readPrivateSeedHex() async {
    try {
      return await _storage.read(key: _keySeed);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> savePrivateSeedHex(String seedHex) async {
    await _storage.write(key: _keySeed, value: seedHex);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _keySeed);
  }
}

class InMemorySecureIdentityStorage implements ISecureIdentityStorage {
  String? _seedHex;

  @override
  Future<String?> readPrivateSeedHex() async => _seedHex;

  @override
  Future<void> savePrivateSeedHex(String seedHex) async {
    _seedHex = seedHex;
  }

  @override
  Future<void> clear() async {
    _seedHex = null;
  }
}
