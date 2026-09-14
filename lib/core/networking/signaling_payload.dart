import 'dart:convert';
import 'package:leechat/core/networking/ice_candidate_model.dart';
import 'package:leechat/core/utils/qr_compressor.dart';

enum SignalingType {
  offer('offer'),
  answer('answer');

  final String value;
  const SignalingType(this.value);

  static SignalingType fromString(String type) {
    switch (type.toLowerCase()) {
      case 'offer':
        return SignalingType.offer;
      case 'answer':
        return SignalingType.answer;
      default:
        throw FormatException('Unknown signaling type: $type');
    }
  }
}

class SignalingPayload {
  final int version;
  final SignalingType type;
  final String senderPeerId;
  final String? targetPeerId;
  final String sdp;
  final List<IceCandidateData> candidates;

  const SignalingPayload({
    this.version = 1,
    required this.type,
    required this.senderPeerId,
    this.targetPeerId,
    required this.sdp,
    this.candidates = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'v': version,
      'type': type.value,
      'senderPeerId': senderPeerId,
      if (targetPeerId != null) 'targetPeerId': targetPeerId,
      'sdp': sdp,
      'candidates': candidates.map((c) => c.toJson()).toList(),
    };
  }

  factory SignalingPayload.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type'] as String?;
    if (typeStr == null) {
      throw const FormatException('Missing signaling type');
    }

    final rawCandidates = json['candidates'] as List<dynamic>? ?? [];
    final candidatesList = rawCandidates
        .map((c) => IceCandidateData.fromJson(c as Map<String, dynamic>))
        .toList();

    return SignalingPayload(
      version: json['v'] as int? ?? 1,
      type: SignalingType.fromString(typeStr),
      senderPeerId: json['senderPeerId'] as String,
      targetPeerId: json['targetPeerId'] as String?,
      sdp: json['sdp'] as String,
      candidates: candidatesList,
    );
  }

  String toRawJson() => jsonEncode(toJson());

  String toCompressedQrString() {
    final raw = toRawJson();
    return QrCompressor.compress(raw);
  }

  factory SignalingPayload.fromQrString(String qrString) {
    final decompressed = QrCompressor.decompress(qrString.trim());
    final decoded = jsonDecode(decompressed) as Map<String, dynamic>;
    return SignalingPayload.fromJson(decoded);
  }
}
