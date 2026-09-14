import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:leechat/core/models/chat_message.dart';
import 'package:leechat/core/models/conversation.dart';
import 'package:leechat/features/chat/domain/chat_repository.dart';

class ChatProvider extends ChangeNotifier {
  final ChatRepository _chatRepository;

  List<Conversation> _conversations = [];
  List<ChatMessage> _activeMessages = [];
  String? _activeConversationPeerId;
  bool _isLoadingConversations = false;
  bool _isLoadingMessages = false;
  String? _errorMessage;

  StreamSubscription<ChatMessage>? _messageReceivedSub;
  StreamSubscription<ChatMessage>? _messageUpdatedSub;

  ChatProvider({required ChatRepository chatRepository})
      : _chatRepository = chatRepository {
    _initStreams();
    loadConversations();
  }

  List<Conversation> get conversations => List.unmodifiable(_conversations);
  List<ChatMessage> get activeMessages => List.unmodifiable(_activeMessages);
  String? get activeConversationPeerId => _activeConversationPeerId;
  bool get isLoadingConversations => _isLoadingConversations;
  bool get isLoadingMessages => _isLoadingMessages;
  String? get errorMessage => _errorMessage;

  void _initStreams() {
    _messageReceivedSub = _chatRepository.onMessageReceived.listen((message) {
      if (message.conversationId == _activeConversationPeerId ||
          message.senderPeerId == _activeConversationPeerId) {
        _activeMessages.add(message);
      }
      loadConversations();
      notifyListeners();
    });

    _messageUpdatedSub =
        _chatRepository.onMessageUpdated.listen((updatedMessage) {
      final index =
          _activeMessages.indexWhere((m) => m.id == updatedMessage.id);
      if (index != -1) {
        _activeMessages[index] = updatedMessage;
      }
      loadConversations();
      notifyListeners();
    });
  }

  Future<void> loadConversations() async {
    _isLoadingConversations = true;
    notifyListeners();

    try {
      _conversations = await _chatRepository.getAllConversations();
    } catch (e) {
      _errorMessage = 'Failed to load conversations: $e';
    } finally {
      _isLoadingConversations = false;
      notifyListeners();
    }
  }

  Future<void> openConversation(String peerId) async {
    _activeConversationPeerId = peerId;
    _isLoadingMessages = true;
    _activeMessages = [];
    notifyListeners();

    try {
      await _chatRepository.markConversationAsRead(peerId);
      _activeMessages =
          await _chatRepository.getMessagesForConversation(peerId);
      await loadConversations();
    } catch (e) {
      _errorMessage = 'Failed to load messages: $e';
    } finally {
      _isLoadingMessages = false;
      notifyListeners();
    }
  }

  void closeConversation() {
    _activeConversationPeerId = null;
    _activeMessages = [];
    notifyListeners();
  }

  Future<ChatMessage?> sendMessage({
    required String senderPeerId,
    required String recipientPeerId,
    required String text,
  }) async {
    if (text.trim().isEmpty) return null;

    try {
      final message = await _chatRepository.sendTextMessage(
        senderPeerId: senderPeerId,
        recipientPeerId: recipientPeerId,
        text: text.trim(),
      );

      if (_activeConversationPeerId == recipientPeerId) {
        final existingIndex =
            _activeMessages.indexWhere((m) => m.id == message.id);
        if (existingIndex == -1) {
          _activeMessages.add(message);
        } else {
          _activeMessages[existingIndex] = message;
        }
      }

      await loadConversations();
      notifyListeners();
      return message;
    } catch (e) {
      _errorMessage = 'Failed to send message: $e';
      notifyListeners();
      return null;
    }
  }

  Future<void> deleteConversation(String peerId) async {
    try {
      await _chatRepository.deleteConversation(peerId);
      if (_activeConversationPeerId == peerId) {
        closeConversation();
      }
      await loadConversations();
    } catch (e) {
      _errorMessage = 'Failed to delete conversation: $e';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _messageReceivedSub?.cancel();
    _messageUpdatedSub?.cancel();
    super.dispose();
  }
}
