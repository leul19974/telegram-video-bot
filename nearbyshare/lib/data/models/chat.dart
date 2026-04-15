import '../../core/constants/enums.dart';
import 'message.dart';

class Chat {
  final String id;
  final String name;
  final ChatType type;
  final List<String> memberIds;
  final Message? lastMessage;
  final int unreadCount;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? avatarUrl;
  final bool isEncrypted;

  Chat({
    required this.id,
    required this.name,
    this.type = ChatType.privateChat,
    required this.memberIds,
    this.lastMessage,
    this.unreadCount = 0,
    DateTime? createdAt,
    this.updatedAt,
    this.avatarUrl,
    this.isEncrypted = true,
  }) : createdAt = createdAt ?? DateTime.now();

  Chat copyWith({
    String? id,
    String? name,
    ChatType? type,
    List<String>? memberIds,
    Message? lastMessage,
    int? unreadCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? avatarUrl,
    bool? isEncrypted,
  }) {
    return Chat(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      memberIds: memberIds ?? this.memberIds,
      lastMessage: lastMessage ?? this.lastMessage,
      unreadCount: unreadCount ?? this.unreadCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isEncrypted: isEncrypted ?? this.isEncrypted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type.index,
        'member_ids': memberIds.join(','),
        'unread_count': unreadCount,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
        'avatar_url': avatarUrl,
        'is_encrypted': isEncrypted ? 1 : 0,
      };

  factory Chat.fromMap(Map<String, dynamic> map, {Message? lastMessage}) =>
      Chat(
        id: map['id'] as String,
        name: map['name'] as String,
        type: ChatType.values[map['type'] as int],
        memberIds: (map['member_ids'] as String).split(','),
        lastMessage: lastMessage,
        unreadCount: map['unread_count'] as int? ?? 0,
        createdAt: DateTime.parse(map['created_at'] as String),
        updatedAt: map['updated_at'] != null
            ? DateTime.parse(map['updated_at'] as String)
            : null,
        avatarUrl: map['avatar_url'] as String?,
        isEncrypted: (map['is_encrypted'] as int?) == 1,
      );

  bool get isGroup => type == ChatType.group;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Chat && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
