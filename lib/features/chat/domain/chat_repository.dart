import 'package:leechat/core/models/chat_message.dart';
import 'package:leechat/core/models/conversation.dart';

abstract class ChatRepository {
  Stream<ChatMessage> get onMessageReceived;
  Stream<ChatMessage> get onMessageUpdated;

  Future<List<Conversation>> getAllConversations();
  Future<Conversation?> getConversation(String peerId);
  Future<List<ChatMessage>> getMessagesForConversation(String conversationId);
  Future<ChatMessage?> getMessageById(String messageId);
  Future<bool> hasMessage(String messageId);

  Future<ChatMessage> sendTextMessage({
    required String senderPeerId,
    required String recipientPeerId,
    required String text,
  });

  Future<void> handleIncomingEnvelope({
    required String localPeerId,
  });

  Future<void> markConversationAsRead(String peerId);
  Future<void> deleteConversation(String peerId);
}
