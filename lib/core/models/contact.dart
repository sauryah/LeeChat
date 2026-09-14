import 'dart:convert';

class Contact {
  final String peerId;
  final String displayName;
  final String publicKeyHex;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Contact({
    required this.peerId,
    required this.displayName,
    required this.publicKeyHex,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'peer_id': peerId,
      'display_name': displayName,
      'public_key': publicKeyHex,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Contact.fromMap(Map<String, dynamic> map) {
    return Contact(
      peerId: map['peer_id'] as String,
      displayName: map['display_name'] as String,
      publicKeyHex: map['public_key'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'v': 1,
      'type': 'leechat_contact',
      'peerId': peerId,
      'displayName': displayName,
      'publicKey': publicKeyHex,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Contact.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String?;
    if (type != 'leechat_contact' && type != 'leechat_identity') {
      throw const FormatException('Invalid contact payload type');
    }
    final now = DateTime.now();
    return Contact(
      peerId: json['peerId'] as String,
      displayName: json['displayName'] as String? ?? 'Peer',
      publicKeyHex: json['publicKey'] as String,
      createdAt: json['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int)
          : now,
      updatedAt: now,
    );
  }

  String toQrString() => jsonEncode(toJson());

  factory Contact.fromQrString(String qrString) {
    final decoded = jsonDecode(qrString) as Map<String, dynamic>;
    return Contact.fromJson(decoded);
  }

  Contact copyWith({
    String? peerId,
    String? displayName,
    String? publicKeyHex,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Contact(
      peerId: peerId ?? this.peerId,
      displayName: displayName ?? this.displayName,
      publicKeyHex: publicKeyHex ?? this.publicKeyHex,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Contact &&
          runtimeType == other.runtimeType &&
          peerId == other.peerId;

  @override
  int get hashCode => peerId.hashCode;
}
