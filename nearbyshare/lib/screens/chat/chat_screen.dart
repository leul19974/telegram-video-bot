import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../providers/app_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/transfer_provider.dart';
import '../../widgets/chat/message_bubble.dart';
import '../../widgets/chat/chat_input_bar.dart';
import '../../core/utils/time_utils.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;

  const ChatScreen({super.key, required this.chatId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _scrollController = ScrollController();
  final _messageController = TextEditingController();
  bool _isAtBottom = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatProvider = context.read<ChatProvider>();
      chatProvider.setActiveChat(widget.chatId);
      chatProvider.loadMessages(widget.chatId);
    });

    _scrollController.addListener(() {
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.offset;
      setState(() => _isAtBottom = maxScroll - currentScroll < 50);

      // Load more when near top
      if (currentScroll < 100) {
        context.read<ChatProvider>().loadMoreMessages(widget.chatId);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ChatProvider>();
    final appProvider = context.watch<AppProvider>();
    final messages = chatProvider.getMessages(widget.chatId);
    final chat = chatProvider.chats.where((c) => c.id == widget.chatId).firstOrNull;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Text(
                (chat?.name ?? '?')[0].toUpperCase(),
                style: TextStyle(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat?.name ?? 'Chat',
                    style: const TextStyle(fontSize: 16),
                  ),
                  if (chat?.isEncrypted == true)
                    Row(
                      children: [
                        Icon(
                          Icons.lock,
                          size: 10,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          'Encrypted',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.attach_file),
            onPressed: () => _pickAndSendFile(context),
          ),
          PopupMenuButton<String>(
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'search', child: Text('Search')),
              const PopupMenuItem(value: 'media', child: Text('Shared Media')),
              const PopupMenuItem(
                  value: 'clear', child: Text('Clear History')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Send a message or share a file',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      final isMe = message.senderId == appProvider.deviceId;
                      final showDateSeparator = index == 0 ||
                          !_isSameDay(
                            messages[index - 1].timestamp,
                            message.timestamp,
                          );

                      return Column(
                        children: [
                          if (showDateSeparator)
                            _DateSeparator(date: message.timestamp),
                          MessageBubble(
                            message: message,
                            isMe: isMe,
                          ),
                        ],
                      );
                    },
                  ),
          ),

          // Input bar
          ChatInputBar(
            controller: _messageController,
            onSend: () => _sendMessage(context),
            onAttach: () => _pickAndSendFile(context),
          ),
        ],
      ),

      // Scroll to bottom FAB
      floatingActionButton: !_isAtBottom && messages.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.only(bottom: 70),
              child: FloatingActionButton.small(
                onPressed: _scrollToBottom,
                child: const Icon(Icons.keyboard_arrow_down),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  void _sendMessage(BuildContext context) {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final appProvider = context.read<AppProvider>();
    context.read<ChatProvider>().sendMessage(
          widget.chatId,
          appProvider.deviceId,
          appProvider.deviceName,
          text,
        );
    _messageController.clear();
    _scrollToBottom();
  }

  Future<void> _pickAndSendFile(BuildContext context) async {
    final chatProvider = context.read<ChatProvider>();
    final transferProvider = context.read<TransferProvider>();

    final result = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (result == null || result.files.isEmpty) return;

    final chat = chatProvider.chats
        .where((c) => c.id == widget.chatId)
        .firstOrNull;
    if (chat == null) return;

    for (final file in result.files) {
      if (file.path != null) {
        for (final memberId in chat.memberIds) {
          await transferProvider.sendFile(
            file.path!,
            memberId,
            chatId: widget.chatId,
          );
        }
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _DateSeparator extends StatelessWidget {
  final DateTime date;

  const _DateSeparator({required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            TimeUtils.formatDateSeparator(date),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
