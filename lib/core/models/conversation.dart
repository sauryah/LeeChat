class Conversation {
  final String id;
  final String peerId;
  final String? lastMessageId;
  final String? lastMessageBody;
  final DateTime lastMessageTimestamp;
  final int unreadCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Conversation({
    required this.id,
    required this.peerId,
    this.lastMessageId,
    this.lastMessageBody,
    required this.lastMessageTimestamp,
    this.unreadCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'peer_id': peerId,
      'last_message_id': lastMessageId,
      'last_message_body': lastMessageBody,
      'last_message_timestamp': lastMessageTimestamp.millisecondsSinceEpoch,
      'unread_count': unreadCount,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Conversation.fromMap(Map<String, dynamic> map) {
    return Conversation(
      id: map['id'] as String,
      peerId: map['peer_id'] as String,
      lastMessageId: map['last_message_id'] as String?,
      lastMessageBody: map['last_message_body'] as String?,
      lastMessageTimestamp: DateTime.fromMillisecondsSinceEpoch(
        map['last_message_timestamp'] as int,
      ),
      unreadCount: map['unread_count'] as int? ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Conversation copyWith({
    String? id,
    String? peerId,
    String? lastMessageId,
    String? lastMessageBody,
    DateTime? lastMessageTimestamp,
    int? unreadCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Conversation(
      id: id ?? this.id,
      peerId: peerId ?? this.peerId,
      lastMessageId: lastMessageId ?? this.lastMessageId,
      lastMessageBody: lastMessageBody ?? this.lastMessageBody,
      lastMessageTimestamp: lastMessageTimestamp ?? this.lastMessageTimestamp,
      unreadCount: unreadCount ?? this.unreadCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Conversation &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
