import '../../core/constants/enums.dart';

class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String? senderName;
  final String content;
  final MessageType type;
  final MessageStatus status;
  final DateTime timestamp;
  final String? fileId;
  final String? replyToId;
  final Map<String, dynamic>? metadata;

  Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    this.senderName,
    required this.content,
    this.type = MessageType.text,
    this.status = MessageStatus.sending,
    DateTime? timestamp,
    this.fileId,
    this.replyToId,
    this.metadata,
  }) : timestamp = timestamp ?? DateTime.now();

  Message copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? senderName,
    String? content,
    MessageType? type,
    MessageStatus? status,
    DateTime? timestamp,
    String? fileId,
    String? replyToId,
    Map<String, dynamic>? metadata,
  }) {
    return Message(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      content: content ?? this.content,
      type: type ?? this.type,
      status: status ?? this.status,
      timestamp: timestamp ?? this.timestamp,
      fileId: fileId ?? this.fileId,
      replyToId: replyToId ?? this.replyToId,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'chat_id': chatId,
        'sender_id': senderId,
        'sender_name': senderName,
        'content': content,
        'type': type.index,
        'status': status.index,
        'timestamp': timestamp.toIso8601String(),
        'file_id': fileId,
        'reply_to_id': replyToId,
      };

  factory Message.fromMap(Map<String, dynamic> map) => Message(
        id: map['id'] as String,
        chatId: map['chat_id'] as String,
        senderId: map['sender_id'] as String,
        senderName: map['sender_name'] as String?,
        content: map['content'] as String,
        type: MessageType.values[map['type'] as int],
        status: MessageStatus.values[map['status'] as int],
        timestamp: DateTime.parse(map['timestamp'] as String),
        fileId: map['file_id'] as String?,
        replyToId: map['reply_to_id'] as String?,
      );

  bool get isFile =>
      type == MessageType.file ||
      type == MessageType.image ||
      type == MessageType.video;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Message && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

enum MessageType {
  text,
  file,
  image,
  video,
  audio,
  system,
}
