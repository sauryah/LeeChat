import 'dart:convert';

class UserIdentity {
  final String peerId;
  final String displayName;
  final String publicKeyHex;
  final DateTime createdAt;

  const UserIdentity({
    required this.peerId,
    required this.displayName,
    required this.publicKeyHex,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'peer_id': peerId,
      'display_name': displayName,
      'public_key': publicKeyHex,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory UserIdentity.fromMap(Map<String, dynamic> map) {
    return UserIdentity(
      peerId: map['peer_id'] as String,
      displayName: map['display_name'] as String,
      publicKeyHex: map['public_key'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'v': 1,
      'type': 'leechat_identity',
      'peerId': peerId,
      'displayName': displayName,
      'publicKey': publicKeyHex,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory UserIdentity.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String?;
    if (type != 'leechat_identity' && type != 'leechat_contact') {
      throw const FormatException('Invalid identity payload type');
    }
    return UserIdentity(
      peerId: json['peerId'] as String,
      displayName: json['displayName'] as String? ?? 'Peer',
      publicKeyHex: json['publicKey'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        json['createdAt'] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  String toQrString() => jsonEncode(toJson());

  factory UserIdentity.fromQrString(String qrString) {
    final decoded = jsonDecode(qrString) as Map<String, dynamic>;
    return UserIdentity.fromJson(decoded);
  }

  UserIdentity copyWith({
    String? peerId,
    String? displayName,
    String? publicKeyHex,
    DateTime? createdAt,
  }) {
    return UserIdentity(
      peerId: peerId ?? this.peerId,
      displayName: displayName ?? this.displayName,
      publicKeyHex: publicKeyHex ?? this.publicKeyHex,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserIdentity &&
          runtimeType == other.runtimeType &&
          peerId == other.peerId &&
          publicKeyHex == other.publicKeyHex;

  @override
  int get hashCode => peerId.hashCode ^ publicKeyHex.hashCode;
}
