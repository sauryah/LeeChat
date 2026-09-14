import 'package:flutter_test/flutter_test.dart';
import 'package:leechat/core/models/message_envelope.dart';
import 'package:leechat/core/networking/ice_candidate_model.dart';
import 'package:leechat/core/networking/signaling_payload.dart';
import 'package:leechat/core/utils/qr_compressor.dart';
import 'package:uuid/uuid.dart';

void main() {
  const uuid = Uuid();
  const validPeerA = 'lee_0123456789abcdef0123456789abcdef';
  const validPeerB = 'lee_fedcba9876543210fedcba9876543210';

  group('Message Envelope Protocol', () {
    test('Serializes and deserializes valid text message envelope', () {
      final msgId = uuid.v4();
      final now = DateTime.now().millisecondsSinceEpoch;

      final envelope = MessageEnvelope.textMessage(
        id: msgId,
        from: validPeerA,
        to: validPeerB,
        text: 'Hello from device A!',
        timestamp: now,
      );

      final raw = envelope.serialize();
      final parsed = MessageEnvelope.deserialize(raw);

      expect(parsed.protocol, equals('leechat/1'));
      expect(parsed.type, equals(EnvelopeType.message));
      expect(parsed.id, equals(msgId));
      expect(parsed.from, equals(validPeerA));
      expect(parsed.to, equals(validPeerB));
      expect(parsed.timestamp, equals(now));
      expect(parsed.messageText, equals('Hello from device A!'));
    });

    test('Serializes and deserializes valid ACK envelope', () {
      final msgId = uuid.v4();
      final now = DateTime.now().millisecondsSinceEpoch;

      final ack = MessageEnvelope.acknowledgement(
        messageId: msgId,
        from: validPeerB,
        to: validPeerA,
        timestamp: now,
      );

      final raw = ack.serialize();
      final parsed = MessageEnvelope.deserialize(raw);

      expect(parsed.protocol, equals('leechat/1'));
      expect(parsed.type, equals(EnvelopeType.ack));
      expect(parsed.id, equals(msgId));
      expect(parsed.from, equals(validPeerB));
      expect(parsed.to, equals(validPeerA));
      expect(parsed.payload['status'], equals('delivered'));
    });

    test('Serializes and deserializes envelope with signature and public key', () {
      final msgId = uuid.v4();
      final now = DateTime.now().millisecondsSinceEpoch;
      final pubKeyHex = 'a' * 64;
      final signatureHex = 'b' * 128;

      final envelope = MessageEnvelope.textMessage(
        id: msgId,
        from: validPeerA,
        to: validPeerB,
        text: 'Signed message payload',
        timestamp: now,
        publicKey: pubKeyHex,
        signature: signatureHex,
      );

      final raw = envelope.serialize();
      final parsed = MessageEnvelope.deserialize(raw);

      expect(parsed.isSigned, isTrue);
      expect(parsed.publicKey, equals(pubKeyHex));
      expect(parsed.signature, equals(signatureHex));
      expect(parsed.canonicalSigningBytes.isNotEmpty, isTrue);
    });

    test('Rejects invalid public key hex format in envelope', () {
      final invalidPubKeyJson = {
        'protocol': 'leechat/1',
        'type': 'message',
        'id': uuid.v4(),
        'from': validPeerA,
        'to': validPeerB,
        'timestamp': 1234567,
        'publicKey': 'not-a-valid-64-char-hex',
        'payload': {'text': 'test'},
      };

      expect(
        () => MessageEnvelope.fromJson(invalidPubKeyJson),
        throwsA(isA<FormatException>()),
      );
    });

    test('Rejects unsupported protocol version', () {
      final invalidJson = {
        'protocol': 'leechat/99',
        'type': 'message',
        'id': uuid.v4(),
        'from': validPeerA,
        'to': validPeerB,
        'timestamp': 1234567,
        'payload': {'text': 'test'},
      };

      expect(
        () => MessageEnvelope.fromJson(invalidJson),
        throwsA(isA<FormatException>()),
      );
    });

    test('Rejects non-UUID message ID', () {
      final invalidJson = {
        'protocol': 'leechat/1',
        'type': 'message',
        'id': 'not-a-valid-uuid',
        'from': validPeerA,
        'to': validPeerB,
        'timestamp': 1234567,
        'payload': {'text': 'test'},
      };

      expect(
        () => MessageEnvelope.fromJson(invalidJson),
        throwsA(isA<FormatException>()),
      );
    });

    test('Rejects invalid sender or recipient peer IDs', () {
      final invalidFrom = {
        'protocol': 'leechat/1',
        'type': 'message',
        'id': uuid.v4(),
        'from': 'invalid_sender',
        'to': validPeerB,
        'timestamp': 1234567,
        'payload': {'text': 'test'},
      };

      expect(
        () => MessageEnvelope.fromJson(invalidFrom),
        throwsA(isA<FormatException>()),
      );
    });

    test('Rejects envelope exceeding maximum size threshold', () {
      // 70 KB payload
      final hugeString = 'X' * (70 * 1024);
      expect(
        () => MessageEnvelope.deserialize(hugeString),
        throwsA(isA<FormatException>()),
      );
    });

    test('Rejects message type without text payload', () {
      final missingText = {
        'protocol': 'leechat/1',
        'type': 'message',
        'id': uuid.v4(),
        'from': validPeerA,
        'to': validPeerB,
        'timestamp': 1234567,
        'payload': {'other': 123},
      };

      expect(
        () => MessageEnvelope.fromJson(missingText),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('Signaling Payload & QR Compression', () {
    test('Compresses and decompresses signaling payload for QR codes', () {
      const offer = SignalingPayload(
        type: SignalingType.offer,
        senderPeerId: validPeerA,
        targetPeerId: validPeerB,
        sdp:
            'v=0\r\no=- 12345 2 IN IP4 127.0.0.1\r\ns=-\r\nt=0 0\r\na=sendrecv\r\n',
        candidates: [
          IceCandidateData(
            candidate:
                'candidate:1 1 UDP 2130706431 192.168.1.100 50000 typ host',
            sdpMid: '0',
            sdpMLineIndex: 0,
          ),
        ],
      );

      final qrString = offer.toCompressedQrString();
      final parsed = SignalingPayload.fromQrString(qrString);

      expect(parsed.type, equals(SignalingType.offer));
      expect(parsed.senderPeerId, equals(validPeerA));
      expect(parsed.targetPeerId, equals(validPeerB));
      expect(parsed.sdp, equals(offer.sdp));
      expect(parsed.candidates.length, equals(1));
      expect(parsed.candidates.first.candidate,
          equals(offer.candidates.first.candidate));
    });

    test('QRCompressor handles plain uncompressed string gracefully', () {
      const plain = '{"test": "hello"}';
      final decompressed = QrCompressor.decompress(plain);
      expect(decompressed, equals(plain));
    });
  });
}
