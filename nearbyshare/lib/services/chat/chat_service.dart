import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:uuid/uuid.dart';
import '../../core/constants/enums.dart';
import '../../core/encryption/encryption_service.dart';
import '../../data/models/chat.dart';
import '../../data/models/message.dart';
import '../../data/repositories/chat_repository.dart';
import '../networking/connection_manager.dart';

/// Chat service with E2E encryption and delivery receipts
class ChatService {
  final SocketConnectionManager _connectionManager;
  final ChatRepository _chatRepository;
  final _uuid = const Uuid();

  // Encryption keys per peer
  final Map<String, Uint8List> _sessionKeys = {};

  // Stream controllers
  final _messageController = StreamController<Message>.broadcast();
  final _chatUpdateController = StreamController<Chat>.broadcast();
  final _receiptController =
      StreamController<MessageReceipt>.broadcast();

  ChatService({
    required SocketConnectionManager connectionManager,
    ChatRepository? chatRepository,
  })  : _connectionManager = connectionManager,
        _chatRepository = chatRepository ?? ChatRepository();

  Stream<Message> get messageStream => _messageController.stream;
  Stream<Chat> get chatUpdateStream => _chatUpdateController.stream;
  Stream<MessageReceipt> get receiptStream => _receiptController.stream;

  /// Create a new private chat with a peer
  Future<Chat> createPrivateChat(String peerId, String peerName) async {
    // Check if chat already exists
    final existing = await _chatRepository.getAllChats();
    for (final chat in existing) {
      if (chat.type == ChatType.privateChat &&
          chat.memberIds.contains(peerId)) {
        return chat;
      }
    }

    final chat = Chat(
      id: _uuid.v4(),
      name: peerName,
      type: ChatType.privateChat,
      memberIds: [peerId],
      isEncrypted: true,
    );

    await _chatRepository.upsertChat(chat);
    _chatUpdateController.add(chat);
    return chat;
  }

  /// Create a group chat
  Future<Chat> createGroupChat(
    String name,
    List<String> memberIds,
  ) async {
    final chat = Chat(
      id: _uuid.v4(),
      name: name,
      type: ChatType.group,
      memberIds: memberIds,
      isEncrypted: true,
    );

    await _chatRepository.upsertChat(chat);
    _chatUpdateController.add(chat);
    return chat;
  }

  /// Send a text message
  Future<Message> sendTextMessage(
    String chatId,
    String senderId,
    String senderName,
    String content,
  ) async {
    final message = Message(
      id: _uuid.v4(),
      chatId: chatId,
      senderId: senderId,
      senderName: senderName,
      content: content,
      type: MessageType.text,
      status: MessageStatus.sending,
    );

    await _chatRepository.insertMessage(message);
    _messageController.add(message);

    // Send to all chat members
    final chat = await _chatRepository.getChatById(chatId);
    if (chat == null) return message;

    for (final memberId in chat.memberIds) {
      if (memberId == senderId) continue;

      Map<String, dynamic> payload = {
        'messageId': message.id,
        'chatId': chatId,
        'content': content,
        'type': message.type.index,
        'senderName': senderName,
        'timestamp': message.timestamp.toIso8601String(),
      };

      // Encrypt if we have a session key
      final key = _sessionKeys[memberId];
      if (key != null) {
        final encrypted = EncryptionService.encryptMessage(content, key);
        payload['content'] = base64Encode(encrypted.data);
        payload['iv'] = base64Encode(encrypted.iv);
        payload['encrypted'] = true;
      }

      await _connectionManager.sendMessage(
        memberId,
        ProtocolMessage(
          type: ProtocolMessageType.chatMessage,
          senderId: senderId,
          payload: payload,
        ),
      );
    }

    // Update status to sent
    final sent = message.copyWith(status: MessageStatus.sent);
    await _chatRepository.updateMessageStatus(message.id, MessageStatus.sent.index);
    _messageController.add(sent);
    return sent;
  }

  /// Send a file message (file shared inline in chat)
  Future<Message> sendFileMessage(
    String chatId,
    String senderId,
    String senderName,
    String filePath,
    String fileName,
    String fileId,
    MessageType type,
  ) async {
    final message = Message(
      id: _uuid.v4(),
      chatId: chatId,
      senderId: senderId,
      senderName: senderName,
      content: fileName,
      type: type,
      status: MessageStatus.sending,
      fileId: fileId,
    );

    await _chatRepository.insertMessage(message);
    _messageController.add(message);
    return message;
  }

  /// Handle incoming chat message from a peer
  Future<void> handleIncomingMessage(
    String peerId,
    Map<String, dynamic> payload,
  ) async {
    String content = payload['content'] as String;

    // Decrypt if encrypted
    if (payload['encrypted'] == true) {
      final key = _sessionKeys[peerId];
      if (key != null) {
        content = EncryptionService.decryptMessage(
          base64Decode(content),
          base64Decode(payload['iv'] as String),
          key,
        );
      }
    }

    final message = Message(
      id: payload['messageId'] as String,
      chatId: payload['chatId'] as String,
      senderId: peerId,
      senderName: payload['senderName'] as String?,
      content: content,
      type: MessageType.values[payload['type'] as int],
      status: MessageStatus.delivered,
      timestamp: DateTime.parse(payload['timestamp'] as String),
      fileId: payload['fileId'] as String?,
    );

    await _chatRepository.insertMessage(message);
    await _chatRepository.incrementUnread(message.chatId);
    _messageController.add(message);

    // Send delivery receipt
    await _sendReceipt(
      peerId,
      message.id,
      message.chatId,
      MessageStatus.delivered,
    );
  }

  /// Handle incoming delivery receipt
  void handleReceipt(String peerId, Map<String, dynamic> payload) {
    final receipt = MessageReceipt(
      messageId: payload['messageId'] as String,
      chatId: payload['chatId'] as String,
      status: MessageStatus.values[payload['status'] as int],
      peerId: peerId,
      timestamp: DateTime.now(),
    );

    _chatRepository.updateMessageStatus(receipt.messageId, receipt.status.index);
    _receiptController.add(receipt);
  }

  /// Send a read receipt for all messages in a chat
  Future<void> markAsRead(String chatId, String readerId) async {
    await _chatRepository.markChatAsRead(chatId);

    final chat = await _chatRepository.getChatById(chatId);
    if (chat == null) return;

    for (final memberId in chat.memberIds) {
      if (memberId == readerId) continue;
      await _sendReceipt(memberId, 'all', chatId, MessageStatus.read);
    }
  }

  Future<void> _sendReceipt(
    String peerId,
    String messageId,
    String chatId,
    MessageStatus status,
  ) async {
    await _connectionManager.sendMessage(
      peerId,
      ProtocolMessage(
        type: ProtocolMessageType.chatReceipt,
        senderId: '',
        payload: {
          'messageId': messageId,
          'chatId': chatId,
          'status': status.index,
        },
      ),
    );
  }

  /// Set encryption key for a peer
  void setSessionKey(String peerId, Uint8List key) {
    _sessionKeys[peerId] = key;
  }

  /// Get all chats
  Future<List<Chat>> getChats() => _chatRepository.getAllChats();

  /// Get messages for a chat
  Future<List<Message>> getMessages(String chatId,
      {int limit = 50, int offset = 0}) {
    return _chatRepository.getMessages(chatId, limit: limit, offset: offset);
  }

  /// Delete a chat
  Future<void> deleteChat(String chatId) async {
    await _chatRepository.deleteChat(chatId);
  }

  /// Search messages
  Future<List<Message>> searchMessages(String query) {
    return _chatRepository.searchMessages(query);
  }

  void dispose() {
    _messageController.close();
    _chatUpdateController.close();
    _receiptController.close();
  }
}

/// Represents a message delivery receipt
class MessageReceipt {
  final String messageId;
  final String chatId;
  final MessageStatus status;
  final String peerId;
  final DateTime timestamp;

  MessageReceipt({
    required this.messageId,
    required this.chatId,
    required this.status,
    required this.peerId,
    required this.timestamp,
  });
}
