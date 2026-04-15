import 'dart:async';
import 'package:flutter/material.dart';
import '../core/constants/enums.dart';
import '../data/models/chat.dart';
import '../data/models/message.dart';
import '../services/chat/chat_service.dart';

/// Manages chat state
class ChatProvider extends ChangeNotifier {
  ChatService? _chatService;

  List<Chat> _chats = [];
  final Map<String, List<Message>> _messages = {};
  String? _activeChatId;
  StreamSubscription? _messageSub;
  StreamSubscription? _chatSub;
  StreamSubscription? _receiptSub;

  List<Chat> get chats => _chats;
  String? get activeChatId => _activeChatId;

  List<Message> getMessages(String chatId) => _messages[chatId] ?? [];

  int get totalUnread =>
      _chats.fold(0, (sum, chat) => sum + chat.unreadCount);

  void setChatService(ChatService service) {
    _chatService = service;
    _messageSub?.cancel();
    _chatSub?.cancel();
    _receiptSub?.cancel();

    _messageSub = service.messageStream.listen(_onMessage);
    _chatSub = service.chatUpdateStream.listen(_onChatUpdate);
    _receiptSub = service.receiptStream.listen(_onReceipt);
  }

  Future<void> loadChats() async {
    if (_chatService == null) return;
    _chats = await _chatService!.getChats();
    notifyListeners();
  }

  Future<void> loadMessages(String chatId) async {
    if (_chatService == null) return;
    _messages[chatId] = await _chatService!.getMessages(chatId);
    notifyListeners();
  }

  Future<void> loadMoreMessages(String chatId) async {
    if (_chatService == null) return;
    final existing = _messages[chatId] ?? [];
    final older = await _chatService!.getMessages(
      chatId,
      offset: existing.length,
    );
    if (older.isNotEmpty) {
      _messages[chatId] = [...older, ...existing];
      notifyListeners();
    }
  }

  void setActiveChat(String? chatId) {
    _activeChatId = chatId;
    if (chatId != null) {
      _chatService?.markAsRead(chatId, '');
      // Update local unread count
      final idx = _chats.indexWhere((c) => c.id == chatId);
      if (idx != -1) {
        _chats[idx] = _chats[idx].copyWith(unreadCount: 0);
      }
    }
    notifyListeners();
  }

  Future<Chat> createPrivateChat(String peerId, String peerName) async {
    final chat = await _chatService!.createPrivateChat(peerId, peerName);
    await loadChats();
    return chat;
  }

  Future<Chat> createGroupChat(String name, List<String> memberIds) async {
    final chat = await _chatService!.createGroupChat(name, memberIds);
    await loadChats();
    return chat;
  }

  Future<void> sendMessage(
    String chatId,
    String senderId,
    String senderName,
    String content,
  ) async {
    await _chatService?.sendTextMessage(chatId, senderId, senderName, content);
  }

  Future<void> sendFileMessage(
    String chatId,
    String senderId,
    String senderName,
    String filePath,
    String fileName,
    String fileId,
    MessageType type,
  ) async {
    await _chatService?.sendFileMessage(
      chatId,
      senderId,
      senderName,
      filePath,
      fileName,
      fileId,
      type,
    );
  }

  Future<void> deleteChat(String chatId) async {
    await _chatService?.deleteChat(chatId);
    _messages.remove(chatId);
    await loadChats();
  }

  void _onMessage(Message message) {
    final messages = _messages[message.chatId] ?? [];

    // Update existing message or add new
    final idx = messages.indexWhere((m) => m.id == message.id);
    if (idx != -1) {
      messages[idx] = message;
    } else {
      messages.add(message);
    }
    _messages[message.chatId] = messages;

    // Update chat list
    loadChats();
    notifyListeners();
  }

  void _onChatUpdate(Chat chat) {
    final idx = _chats.indexWhere((c) => c.id == chat.id);
    if (idx != -1) {
      _chats[idx] = chat;
    } else {
      _chats.insert(0, chat);
    }
    notifyListeners();
  }

  void _onReceipt(MessageReceipt receipt) {
    final messages = _messages[receipt.chatId];
    if (messages == null) return;

    if (receipt.messageId == 'all') {
      // Mark all messages as read
      for (var i = 0; i < messages.length; i++) {
        if (messages[i].status != MessageStatus.read) {
          messages[i] = messages[i].copyWith(status: receipt.status);
        }
      }
    } else {
      final idx = messages.indexWhere((m) => m.id == receipt.messageId);
      if (idx != -1) {
        messages[idx] = messages[idx].copyWith(status: receipt.status);
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    _chatSub?.cancel();
    _receiptSub?.cancel();
    super.dispose();
  }
}
