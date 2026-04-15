import 'package:flutter/material.dart';
import '../../core/constants/enums.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/chat.dart';

class ChatListTile extends StatelessWidget {
  final Chat chat;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const ChatListTile({
    super.key,
    required this.chat,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: theme.colorScheme.primaryContainer,
        child: chat.isGroup
            ? Icon(Icons.group, color: theme.colorScheme.onPrimaryContainer)
            : Text(
                chat.name[0].toUpperCase(),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              chat.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight:
                    chat.unreadCount > 0 ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          if (chat.lastMessage != null)
            Text(
              TimeUtils.formatMessageTime(chat.lastMessage!.timestamp),
              style: TextStyle(
                fontSize: 12,
                color: chat.unreadCount > 0
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline,
              ),
            ),
        ],
      ),
      subtitle: Row(
        children: [
          // Message status for sent messages
          if (chat.lastMessage != null) ...[
            if (chat.lastMessage!.status == MessageStatus.read)
              const Icon(Icons.done_all, size: 16, color: Colors.blue)
            else if (chat.lastMessage!.status == MessageStatus.delivered)
              Icon(Icons.done_all, size: 16, color: theme.colorScheme.outline)
            else if (chat.lastMessage!.status == MessageStatus.sent)
              Icon(Icons.check, size: 16, color: theme.colorScheme.outline),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Text(
              chat.lastMessage?.content ?? 'No messages yet',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.colorScheme.outline,
                fontWeight:
                    chat.unreadCount > 0 ? FontWeight.w500 : FontWeight.normal,
              ),
            ),
          ),
          if (chat.unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${chat.unreadCount}',
                style: TextStyle(
                  color: theme.colorScheme.onPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
