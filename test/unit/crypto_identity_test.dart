import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:leechat/core/crypto/crypto_service.dart';
import 'package:leechat/core/models/user_identity.dart';
import 'package:leechat/core/utils/validators.dart';

void main() {
  late CryptoService cryptoService;

  setUp(() {
    cryptoService = CryptoService();
  });

  group('Cryptographic Identity & Peer ID', () {
    test('Generates valid Ed25519 keypair and deterministic peer ID', () async {
      final keyPair = await cryptoService.generateIdentityKeyPair();

      expect(keyPair.publicKeyBytes.length, equals(32));
      expect(keyPair.privateSeedBytes.length, equals(32));
      expect(keyPair.publicKeyHex.length, equals(64));
      expect(keyPair.privateSeedHex.length, equals(64));

      // Peer ID format: lee_<32 hex chars>
      expect(keyPair.peerId, startsWith('lee_'));
      expect(keyPair.peerId.length, equals(36)); // 'lee_' (4) + 32 hex chars
      expect(Validators.isValidPeerId(keyPair.peerId), isTrue);
    });

    test('Derives identical peer ID for the same public key', () async {
      final keyPair1 = await cryptoService.generateIdentityKeyPair();
      final peerIdA = await cryptoService.derivePeerId(keyPair1.publicKeyBytes);
      final peerIdB = await cryptoService.derivePeerId(keyPair1.publicKeyBytes);

      expect(peerIdA, equals(peerIdB));
      expect(peerIdA, equals(keyPair1.peerId));
    });

    test('Restores identical keypair and peer ID from private seed', () async {
      final original = await cryptoService.generateIdentityKeyPair();
      final restored =
          await cryptoService.restoreIdentityFromHex(original.privateSeedHex);

      expect(restored.publicKeyHex, equals(original.publicKeyHex));
      expect(restored.peerId, equals(original.peerId));
      expect(restored.privateSeedHex, equals(original.privateSeedHex));
    });

    test('Signs message and verifies valid signature correctly', () async {
      final keyPair = await cryptoService.generateIdentityKeyPair();
      final message = utf8.encode('Hello, LeeChat direct P2P messaging!');

      final signature = await cryptoService.sign(message, keyPair);
      expect(signature.length, equals(64)); // Ed25519 signatures are 64 bytes

      final isValid = await cryptoService.verify(
        message: message,
        signature: signature,
        publicKeyBytes: keyPair.publicKeyBytes,
      );
      expect(isValid, isTrue);
    });

    test('Fails verification when message or signature is tampered', () async {
      final keyPair = await cryptoService.generateIdentityKeyPair();
      final message = utf8.encode('Original message');
      final tamperedMessage = utf8.encode('Tampered message');

      final signature = await cryptoService.sign(message, keyPair);

      final isTamperedValid = await cryptoService.verify(
        message: tamperedMessage,
        signature: signature,
        publicKeyBytes: keyPair.publicKeyBytes,
      );
      expect(isTamperedValid, isFalse);
    });

    test('Peer ID validation rejects invalid formats', () {
      expect(Validators.isValidPeerId(null), isFalse);
      expect(Validators.isValidPeerId(''), isFalse);
      expect(Validators.isValidPeerId('alice_123'), isFalse);
      expect(Validators.isValidPeerId('lee_invalid_characters!'), isFalse);
      expect(Validators.isValidPeerId('lee_short'), isFalse);
      expect(
        Validators.isValidPeerId('lee_0123456789abcdef0123456789abcdef'),
        isTrue,
      );
    });

    test('UserIdentity serializes to QR and deserializes accurately', () {
      final now = DateTime.now();
      final identity = UserIdentity(
        peerId: 'lee_0123456789abcdef0123456789abcdef',
        displayName: 'Alice',
        publicKeyHex: 'a' * 64,
        createdAt: now,
      );

      final qrString = identity.toQrString();
      final parsed = UserIdentity.fromQrString(qrString);

      expect(parsed.peerId, equals(identity.peerId));
      expect(parsed.displayName, equals(identity.displayName));
      expect(parsed.publicKeyHex, equals(identity.publicKeyHex));
      expect(
        parsed.createdAt.millisecondsSinceEpoch,
        equals(identity.createdAt.millisecondsSinceEpoch),
      );
    });
  });
}
