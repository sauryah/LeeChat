import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:leechat/core/crypto/identity_keypair.dart';

abstract class ICryptoService {
  Future<IdentityKeyPair> generateIdentityKeyPair();
  Future<IdentityKeyPair> restoreIdentityFromSeed(List<int> seedBytes);
  Future<IdentityKeyPair> restoreIdentityFromHex(String seedHex);
  Future<String> derivePeerId(List<int> publicKeyBytes);
  Future<Uint8List> sign(List<int> message, IdentityKeyPair keyPair);
  Future<bool> verify({
    required List<int> message,
    required List<int> signature,
    required List<int> publicKeyBytes,
  });
  String bytesToHex(List<int> bytes);
  Uint8List hexToBytes(String hex);
}

class CryptoService implements ICryptoService {
  final Ed25519 _ed25519 = Ed25519();
  final Sha256 _sha256 = Sha256();

  @override
  Future<IdentityKeyPair> generateIdentityKeyPair() async {
    final keyPair = await _ed25519.newKeyPair();
    final pubKey = await keyPair.extractPublicKey();
    final seed = await keyPair.extractPrivateKeyBytes();
    final peerId = await derivePeerId(pubKey.bytes);

    return IdentityKeyPair(
      publicKeyBytes: Uint8List.fromList(pubKey.bytes),
      privateSeedBytes: Uint8List.fromList(seed),
      peerId: peerId,
    );
  }

  @override
  Future<IdentityKeyPair> restoreIdentityFromSeed(List<int> seedBytes) async {
    final keyPair = await _ed25519.newKeyPairFromSeed(seedBytes);
    final pubKey = await keyPair.extractPublicKey();
    final peerId = await derivePeerId(pubKey.bytes);

    return IdentityKeyPair(
      publicKeyBytes: Uint8List.fromList(pubKey.bytes),
      privateSeedBytes: Uint8List.fromList(seedBytes),
      peerId: peerId,
    );
  }

  @override
  Future<IdentityKeyPair> restoreIdentityFromHex(String seedHex) async {
    final bytes = hexToBytes(seedHex);
    return restoreIdentityFromSeed(bytes);
  }

  @override
  Future<String> derivePeerId(List<int> publicKeyBytes) async {
    final hash = await _sha256.hash(publicKeyBytes);
    // Take first 16 bytes (128 bits) of SHA-256 for a compact 32-character hex ID
    final idHex = hash.bytes
        .sublist(0, 16)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return 'lee_$idHex';
  }

  @override
  Future<Uint8List> sign(List<int> message, IdentityKeyPair keyPair) async {
    final kp = await _ed25519.newKeyPairFromSeed(keyPair.privateSeedBytes);
    final signature = await _ed25519.sign(message, keyPair: kp);
    return Uint8List.fromList(signature.bytes);
  }

  @override
  Future<bool> verify({
    required List<int> message,
    required List<int> signature,
    required List<int> publicKeyBytes,
  }) async {
    final signatureObj = Signature(
      signature,
      publicKey: SimplePublicKey(publicKeyBytes, type: KeyPairType.ed25519),
    );
    return _ed25519.verify(message, signature: signatureObj);
  }

  @override
  String bytesToHex(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  @override
  Uint8List hexToBytes(String hex) {
    return IdentityKeyPair.hexToBytes(hex);
  }
}
