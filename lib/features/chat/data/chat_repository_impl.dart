import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:leechat/core/crypto/crypto_service.dart';
import 'package:leechat/core/database/app_database.dart';
import 'package:leechat/core/models/chat_message.dart';
import 'package:leechat/core/models/conversation.dart';
import 'package:leechat/core/models/message_envelope.dart';
import 'package:leechat/features/chat/domain/chat_repository.dart';
import 'package:leechat/features/connection/domain/connection_repository.dart';
import 'package:leechat/features/identity/domain/identity_repository.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class ChatRepositoryImpl implements ChatRepository {
  final AppDatabase _database;
  final ConnectionRepository _connectionRepository;
  final ICryptoService _cryptoService;
  final IdentityRepository _identityRepository;
  final Uuid _uuid = const Uuid();

  final StreamController<ChatMessage> _messageReceivedController =
      StreamController<ChatMessage>.broadcast();
  final StreamController<ChatMessage> _messageUpdatedController =
      StreamController<ChatMessage>.broadcast();

  StreamSubscription<MessageEnvelope>? _envelopeSubscription;

  ChatRepositoryImpl({
    required AppDatabase database,
    required ConnectionRepository connectionRepository,
    required ICryptoService cryptoService,
    required IdentityRepository identityRepository,
  })  : _database = database,
        _connectionRepository = connectionRepository,
        _cryptoService = cryptoService,
        _identityRepository = identityRepository;

  @override
  Stream<ChatMessage> get onMessageReceived =>
      _messageReceivedController.stream;

  @override
  Stream<ChatMessage> get onMessageUpdated => _messageUpdatedController.stream;

  @override
  Future<void> handleIncomingEnvelope({required String localPeerId}) async {
    await _envelopeSubscription?.cancel();
    _envelopeSubscription = _connectionRepository.onEnvelopeReceived.listen(
      (envelope) => _processEnvelope(envelope, localPeerId),
    );
  }

  Future<void> _processEnvelope(
      MessageEnvelope envelope, String localPeerId) async {
    debugPrint(
        '[ChatRepository] Processing envelope: ${envelope.type.value} id=${envelope.id}');

    if (envelope.type == EnvelopeType.message) {
      // 1. Verify Cryptographic Signature & Authenticity
      if (envelope.isSigned) {
        final pubKeyBytes = _cryptoService.hexToBytes(envelope.publicKey!);
        final derivedPeerId = await _cryptoService.derivePeerId(pubKeyBytes);

        if (derivedPeerId != envelope.from) {
          debugPrint(
              '[ChatRepository] SECURITY ALERT: "from" ID (${envelope.from}) does not match public key ($derivedPeerId)');
          return;
        }

        final isValidSignature = await _cryptoService.verify(
          message: envelope.canonicalSigningBytes,
          signature: _cryptoService.hexToBytes(envelope.signature!),
          publicKeyBytes: pubKeyBytes,
        );

        if (!isValidSignature) {
          debugPrint(
              '[ChatRepository] SECURITY ALERT: Invalid Ed25519 signature for message ${envelope.id}');
          return;
        }
      } else {
        debugPrint(
            '[ChatRepository] REJECTED: Message envelope ${envelope.id} is unsigned');
        return;
      }

      // 2. Immediately send signed ACK back
      var ackEnvelope = MessageEnvelope.acknowledgement(
        messageId: envelope.id,
        from: localPeerId,
        to: envelope.from,
      );

      final localKeyPair = await _identityRepository.getKeyPair();
      if (localKeyPair != null) {
        final ackSig = await _cryptoService.sign(
          ackEnvelope.canonicalSigningBytes,
          localKeyPair,
        );
        ackEnvelope = ackEnvelope.copyWith(
          publicKey: localKeyPair.publicKeyHex,
          signature: _cryptoService.bytesToHex(ackSig),
        );
      }

      await _connectionRepository.sendEnvelope(ackEnvelope);

      // 3. Check for duplicate UUID
      final isDuplicate = await hasMessage(envelope.id);
      if (isDuplicate) {
        debugPrint('[ChatRepository] Duplicate message ${envelope.id} ignored');
        return;
      }

      // 4. Persist incoming message
      final text = envelope.messageText ?? '';
      final timestamp = DateTime.fromMillisecondsSinceEpoch(envelope.timestamp);
      final conversationId = envelope.from;

      final message = ChatMessage(
        id: envelope.id,
        conversationId: conversationId,
        senderPeerId: envelope.from,
        recipientPeerId: localPeerId,
        body: text,
        timestamp: timestamp,
        deliveryState: MessageDeliveryState.delivered,
        direction: MessageDirection.incoming,
      );

      final db = await _database.database;
      await db.transaction((txn) async {
        // Update or insert conversation first to satisfy foreign key constraint
        final convResults = await txn.query(
          'conversations',
          where: 'peer_id = ?',
          whereArgs: [conversationId],
        );

        if (convResults.isEmpty) {
          final newConv = Conversation(
            id: conversationId,
            peerId: conversationId,
            lastMessageId: message.id,
            lastMessageBody: message.body,
            lastMessageTimestamp: message.timestamp,
            unreadCount: 1,
            createdAt: timestamp,
            updatedAt: timestamp,
          );
          await txn.insert('conversations', newConv.toMap());
        } else {
          final existing = Conversation.fromMap(convResults.first);
          final updatedConv = existing.copyWith(
            lastMessageId: message.id,
            lastMessageBody: message.body,
            lastMessageTimestamp: message.timestamp,
            unreadCount: existing.unreadCount + 1,
            updatedAt: timestamp,
          );
          await txn.update(
            'conversations',
            updatedConv.toMap(),
            where: 'id = ?',
            whereArgs: [existing.id],
          );
        }

        // Insert message row
        await txn.insert(
          'messages',
          message.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      });

      _messageReceivedController.add(message);
    } else if (envelope.type == EnvelopeType.ack) {
      // Update local message to delivered
      final messageId = envelope.id;
      final existingMessage = await getMessageById(messageId);
      if (existingMessage != null) {
        final updatedMessage = existingMessage.copyWith(
          deliveryState: MessageDeliveryState.delivered,
        );
        final db = await _database.database;
        await db.update(
          'messages',
          {'delivery_state': MessageDeliveryState.delivered.value},
          where: 'id = ?',
          whereArgs: [messageId],
        );
        _messageUpdatedController.add(updatedMessage);
        debugPrint('[ChatRepository] Message $messageId marked DELIVERED');
      }
    }
  }

  @override
  Future<ChatMessage> sendTextMessage({
    required String senderPeerId,
    required String recipientPeerId,
    required String text,
  }) async {
    final messageId = _uuid.v4();
    final now = DateTime.now();
    final conversationId = recipientPeerId;

    var message = ChatMessage(
      id: messageId,
      conversationId: conversationId,
      senderPeerId: senderPeerId,
      recipientPeerId: recipientPeerId,
      body: text,
      timestamp: now,
      deliveryState: MessageDeliveryState.sending,
      direction: MessageDirection.outgoing,
    );

    final db = await _database.database;
    await db.transaction((txn) async {
      // Upsert conversation row first to satisfy foreign key constraint
      final convResults = await txn.query(
        'conversations',
        where: 'peer_id = ?',
        whereArgs: [conversationId],
      );

      if (convResults.isEmpty) {
        final newConv = Conversation(
          id: conversationId,
          peerId: conversationId,
          lastMessageId: message.id,
          lastMessageBody: message.body,
          lastMessageTimestamp: message.timestamp,
          unreadCount: 0,
          createdAt: now,
          updatedAt: now,
        );
        await txn.insert('conversations', newConv.toMap());
      } else {
        final existing = Conversation.fromMap(convResults.first);
        final updatedConv = existing.copyWith(
          lastMessageId: message.id,
          lastMessageBody: message.body,
          lastMessageTimestamp: message.timestamp,
          updatedAt: now,
        );
        await txn.update(
          'conversations',
          updatedConv.toMap(),
          where: 'id = ?',
          whereArgs: [existing.id],
        );
      }

      // Insert message row
      await txn.insert('messages', message.toMap());
    });

    // Sign and send envelope over WebRTC DataChannel
    var envelope = MessageEnvelope.textMessage(
      id: messageId,
      from: senderPeerId,
      to: recipientPeerId,
      text: text,
      timestamp: now.millisecondsSinceEpoch,
    );

    final localKeyPair = await _identityRepository.getKeyPair();
    if (localKeyPair != null) {
      final sigBytes = await _cryptoService.sign(
        envelope.canonicalSigningBytes,
        localKeyPair,
      );
      envelope = envelope.copyWith(
        publicKey: localKeyPair.publicKeyHex,
        signature: _cryptoService.bytesToHex(sigBytes),
      );
    }

    final isSent = await _connectionRepository.sendEnvelope(envelope);

    if (isSent) {
      message = message.copyWith(deliveryState: MessageDeliveryState.sent);
    } else {
      message = message.copyWith(deliveryState: MessageDeliveryState.failed);
    }

    await db.update(
      'messages',
      {'delivery_state': message.deliveryState.value},
      where: 'id = ?',
      whereArgs: [messageId],
    );

    _messageUpdatedController.add(message);
    return message;
  }

  @override
  Future<List<Conversation>> getAllConversations() async {
    final db = await _database.database;
    final results = await db.query(
      'conversations',
      orderBy: 'last_message_timestamp DESC',
    );
    return results.map((r) => Conversation.fromMap(r)).toList();
  }

  @override
  Future<Conversation?> getConversation(String peerId) async {
    final db = await _database.database;
    final results = await db.query(
      'conversations',
      where: 'peer_id = ?',
      whereArgs: [peerId],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return Conversation.fromMap(results.first);
  }

  @override
  Future<List<ChatMessage>> getMessagesForConversation(
      String conversationId) async {
    final db = await _database.database;
    final results = await db.query(
      'messages',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'timestamp ASC',
    );
    return results.map((r) => ChatMessage.fromMap(r)).toList();
  }

  @override
  Future<ChatMessage?> getMessageById(String messageId) async {
    final db = await _database.database;
    final results = await db.query(
      'messages',
      where: 'id = ?',
      whereArgs: [messageId],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return ChatMessage.fromMap(results.first);
  }

  @override
  Future<bool> hasMessage(String messageId) async {
    final db = await _database.database;
    final results = await db.query(
      'messages',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [messageId],
      limit: 1,
    );
    return results.isNotEmpty;
  }

  @override
  Future<void> markConversationAsRead(String peerId) async {
    final db = await _database.database;
    await db.update(
      'conversations',
      {'unread_count': 0},
      where: 'peer_id = ?',
      whereArgs: [peerId],
    );
  }

  @override
  Future<void> deleteConversation(String peerId) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete(
        'messages',
        where: 'conversation_id = ?',
        whereArgs: [peerId],
      );
      await txn.delete(
        'conversations',
        where: 'peer_id = ?',
        whereArgs: [peerId],
      );
    });
  }

  void dispose() {
    _envelopeSubscription?.cancel();
    _messageReceivedController.close();
    _messageUpdatedController.close();
  }
}
