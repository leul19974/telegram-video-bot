import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/chat.dart';
import '../models/message.dart';


class ChatRepository {
  final DatabaseHelper _db;

  ChatRepository({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  /// Get all chats ordered by last update
  Future<List<Chat>> getAllChats() async {
    final db = await _db.database;
    final chatMaps = await db.query('chats', orderBy: 'updated_at DESC');

    final chats = <Chat>[];
    for (final map in chatMaps) {
      final lastMsgMaps = await db.query(
        'messages',
        where: 'chat_id = ?',
        whereArgs: [map['id']],
        orderBy: 'timestamp DESC',
        limit: 1,
      );
      final lastMessage =
          lastMsgMaps.isNotEmpty ? Message.fromMap(lastMsgMaps.first) : null;
      chats.add(Chat.fromMap(map, lastMessage: lastMessage));
    }
    return chats;
  }

  /// Get a single chat by ID
  Future<Chat?> getChatById(String chatId) async {
    final db = await _db.database;
    final maps = await db.query('chats', where: 'id = ?', whereArgs: [chatId]);
    if (maps.isEmpty) return null;

    final lastMsgMaps = await db.query(
      'messages',
      where: 'chat_id = ?',
      whereArgs: [chatId],
      orderBy: 'timestamp DESC',
      limit: 1,
    );
    final lastMessage =
        lastMsgMaps.isNotEmpty ? Message.fromMap(lastMsgMaps.first) : null;
    return Chat.fromMap(maps.first, lastMessage: lastMessage);
  }

  /// Create or update a chat
  Future<void> upsertChat(Chat chat) async {
    final db = await _db.database;
    await db.insert(
      'chats',
      chat.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Delete a chat and its messages
  Future<void> deleteChat(String chatId) async {
    final db = await _db.database;
    await db.delete('messages', where: 'chat_id = ?', whereArgs: [chatId]);
    await db.delete('chats', where: 'id = ?', whereArgs: [chatId]);
  }

  /// Get messages for a chat with pagination
  Future<List<Message>> getMessages(
    String chatId, {
    int limit = 50,
    int offset = 0,
  }) async {
    final db = await _db.database;
    final maps = await db.query(
      'messages',
      where: 'chat_id = ?',
      whereArgs: [chatId],
      orderBy: 'timestamp DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map(Message.fromMap).toList().reversed.toList();
  }

  /// Insert a new message
  Future<void> insertMessage(Message message) async {
    final db = await _db.database;
    await db.insert('messages', message.toMap());

    // Update chat's updated_at and unread count
    await db.update(
      'chats',
      {'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [message.chatId],
    );
  }

  /// Update message status
  Future<void> updateMessageStatus(String messageId, int statusIndex) async {
    final db = await _db.database;
    await db.update(
      'messages',
      {'status': statusIndex},
      where: 'id = ?',
      whereArgs: [messageId],
    );
  }

  /// Mark all messages in a chat as read
  Future<void> markChatAsRead(String chatId) async {
    final db = await _db.database;
    await db.update(
      'chats',
      {'unread_count': 0},
      where: 'id = ?',
      whereArgs: [chatId],
    );
  }

  /// Search messages
  Future<List<Message>> searchMessages(String query) async {
    final db = await _db.database;
    final maps = await db.query(
      'messages',
      where: 'content LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'timestamp DESC',
      limit: 100,
    );
    return maps.map(Message.fromMap).toList();
  }

  /// Get unread count for a chat
  Future<int> getUnreadCount(String chatId) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT unread_count FROM chats WHERE id = ?',
      [chatId],
    );
    if (result.isEmpty) return 0;
    return result.first['unread_count'] as int? ?? 0;
  }

  /// Increment unread count
  Future<void> incrementUnread(String chatId) async {
    final db = await _db.database;
    await db.rawUpdate(
      'UPDATE chats SET unread_count = unread_count + 1 WHERE id = ?',
      [chatId],
    );
  }
}
