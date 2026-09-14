import 'dart:convert';
import 'package:leechat/core/utils/validators.dart';

enum EnvelopeType {
  message('message'),
  ack('ack'),
  typing('typing'),
  file('file'),
  voice('voice'),
  call('call'),
  presence('presence');

  final String value;
  const EnvelopeType(this.value);

  static EnvelopeType fromString(String type) {
    for (final val in EnvelopeType.values) {
      if (val.value == type.toLowerCase()) {
        return val;
      }
    }
    throw FormatException('Unknown envelope type: $type');
  }
}

class MessageEnvelope {
  static const String currentProtocol = 'leechat/1';
  static const int maxPayloadSizeBytes = 65536; // 64 KB safety limit

  final String protocol;
  final EnvelopeType type;
  final String id;
  final String from;
  final String to;
  final int timestamp;
  final String? publicKey;
  final String? signature;
  final Map<String, dynamic> payload;

  const MessageEnvelope({
    this.protocol = currentProtocol,
    required this.type,
    required this.id,
    required this.from,
    required this.to,
    required this.timestamp,
    this.publicKey,
    this.signature,
    required this.payload,
  });

  factory MessageEnvelope.textMessage({
    required String id,
    required String from,
    required String to,
    required String text,
    int? timestamp,
    String? publicKey,
    String? signature,
  }) {
    return MessageEnvelope(
      protocol: currentProtocol,
      type: EnvelopeType.message,
      id: id,
      from: from,
      to: to,
      timestamp: timestamp ?? DateTime.now().millisecondsSinceEpoch,
      publicKey: publicKey,
      signature: signature,
      payload: {'text': text},
    );
  }

  factory MessageEnvelope.acknowledgement({
    required String messageId,
    required String from,
    required String to,
    int? timestamp,
    String? publicKey,
    String? signature,
  }) {
    return MessageEnvelope(
      protocol: currentProtocol,
      type: EnvelopeType.ack,
      id: messageId,
      from: from,
      to: to,
      timestamp: timestamp ?? DateTime.now().millisecondsSinceEpoch,
      publicKey: publicKey,
      signature: signature,
      payload: {'status': 'delivered'},
    );
  }

  String? get messageText {
    if (type == EnvelopeType.message && payload.containsKey('text')) {
      final text = payload['text'];
      return text is String ? text : null;
    }
    return null;
  }

  bool get isSigned =>
      publicKey != null &&
      publicKey!.isNotEmpty &&
      signature != null &&
      signature!.isNotEmpty;

  List<int> get canonicalSigningBytes {
    return utf8.encode(
      '$protocol:${type.value}:$id:$from:$to:$timestamp:${jsonEncode(payload)}',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'protocol': protocol,
      'type': type.value,
      'id': id,
      'from': from,
      'to': to,
      'timestamp': timestamp,
      if (publicKey != null) 'publicKey': publicKey,
      if (signature != null) 'signature': signature,
      'payload': payload,
    };
  }

  String serialize() => jsonEncode(toJson());

  factory MessageEnvelope.fromJson(Map<String, dynamic> json) {
    final protocol = json['protocol'] as String?;
    if (protocol == null || protocol != currentProtocol) {
      throw FormatException('Unsupported or missing protocol: $protocol');
    }

    final typeStr = json['type'] as String?;
    if (typeStr == null) {
      throw const FormatException('Missing envelope type');
    }
    final type = EnvelopeType.fromString(typeStr);

    final id = json['id'] as String?;
    if (id == null || !Validators.isValidUuid(id)) {
      throw FormatException('Invalid or missing message ID: $id');
    }

    final from = json['from'] as String?;
    if (from == null || !Validators.isValidPeerId(from)) {
      throw FormatException('Invalid or missing "from" peer ID: $from');
    }

    final to = json['to'] as String?;
    if (to == null || !Validators.isValidPeerId(to)) {
      throw FormatException('Invalid or missing "to" peer ID: $to');
    }

    final timestamp = json['timestamp'] as int?;
    if (timestamp == null || timestamp <= 0) {
      throw const FormatException('Invalid timestamp');
    }

    final publicKey = json['publicKey'] as String?;
    if (publicKey != null && !Validators.isValidPublicKeyHex(publicKey)) {
      throw FormatException('Invalid public key hex format: $publicKey');
    }

    final signature = json['signature'] as String?;

    final payload = json['payload'];
    if (payload == null || payload is! Map<String, dynamic>) {
      throw const FormatException('Payload must be a JSON object');
    }

    // Specific type validations
    if (type == EnvelopeType.message) {
      if (!payload.containsKey('text') || payload['text'] is! String) {
        throw const FormatException(
            'Message envelope must contain text string');
      }
      final text = payload['text'] as String;
      if (text.length > 32768) {
        throw const FormatException('Message body exceeds length limit');
      }
    }

    return MessageEnvelope(
      protocol: protocol,
      type: type,
      id: id,
      from: from,
      to: to,
      timestamp: timestamp,
      publicKey: publicKey,
      signature: signature,
      payload: payload,
    );
  }

  factory MessageEnvelope.deserialize(String raw) {
    if (raw.length > maxPayloadSizeBytes) {
      throw FormatException(
          'Payload exceeds maximum size: ${raw.length} bytes');
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Envelope must be a JSON object');
    }
    return MessageEnvelope.fromJson(decoded);
  }

  MessageEnvelope copyWith({
    String? protocol,
    EnvelopeType? type,
    String? id,
    String? from,
    String? to,
    int? timestamp,
    String? publicKey,
    String? signature,
    Map<String, dynamic>? payload,
  }) {
    return MessageEnvelope(
      protocol: protocol ?? this.protocol,
      type: type ?? this.type,
      id: id ?? this.id,
      from: from ?? this.from,
      to: to ?? this.to,
      timestamp: timestamp ?? this.timestamp,
      publicKey: publicKey ?? this.publicKey,
      signature: signature ?? this.signature,
      payload: payload ?? this.payload,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageEnvelope &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          type == other.type &&
          from == other.from &&
          to == other.to;

  @override
  int get hashCode => id.hashCode ^ type.hashCode ^ from.hashCode;
}
