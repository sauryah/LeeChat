enum MessageDeliveryState {
  sending,
  sent,
  delivered,
  failed;

  static MessageDeliveryState fromString(String state) {
    switch (state.toLowerCase()) {
      case 'sending':
        return MessageDeliveryState.sending;
      case 'sent':
        return MessageDeliveryState.sent;
      case 'delivered':
        return MessageDeliveryState.delivered;
      case 'failed':
        return MessageDeliveryState.failed;
      default:
        return MessageDeliveryState.sent;
    }
  }

  String get value => name;
}

enum MessageDirection {
  outgoing,
  incoming;

  static MessageDirection fromString(String direction) {
    return direction.toLowerCase() == 'incoming'
        ? MessageDirection.incoming
        : MessageDirection.outgoing;
  }

  String get value => name;
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderPeerId;
  final String recipientPeerId;
  final String body;
  final DateTime timestamp;
  final MessageDeliveryState deliveryState;
  final MessageDirection direction;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderPeerId,
    required this.recipientPeerId,
    required this.body,
    required this.timestamp,
    required this.deliveryState,
    required this.direction,
  });

  bool get isOutgoing => direction == MessageDirection.outgoing;
  bool get isIncoming => direction == MessageDirection.incoming;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'sender_peer_id': senderPeerId,
      'recipient_peer_id': recipientPeerId,
      'body': body,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'delivery_state': deliveryState.value,
      'direction': direction.value,
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] as String,
      conversationId: map['conversation_id'] as String,
      senderPeerId: map['sender_peer_id'] as String,
      recipientPeerId: map['recipient_peer_id'] as String,
      body: map['body'] as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      deliveryState: MessageDeliveryState.fromString(
        map['delivery_state'] as String,
      ),
      direction: MessageDirection.fromString(
        map['direction'] as String,
      ),
    );
  }

  ChatMessage copyWith({
    String? id,
    String? conversationId,
    String? senderPeerId,
    String? recipientPeerId,
    String? body,
    DateTime? timestamp,
    MessageDeliveryState? deliveryState,
    MessageDirection? direction,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderPeerId: senderPeerId ?? this.senderPeerId,
      recipientPeerId: recipientPeerId ?? this.recipientPeerId,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      deliveryState: deliveryState ?? this.deliveryState,
      direction: direction ?? this.direction,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatMessage &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
