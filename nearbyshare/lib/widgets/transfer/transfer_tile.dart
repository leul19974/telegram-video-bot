import 'package:flutter/material.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import '../../core/constants/enums.dart';
import '../../core/utils/file_utils.dart';
import '../../core/utils/time_utils.dart';
import '../../data/models/file_transfer.dart';

class TransferTile extends StatelessWidget {
  final FileTransfer transfer;
  final VoidCallback? onPause;
  final VoidCallback? onResume;
  final VoidCallback? onCancel;

  const TransferTile({
    super.key,
    required this.transfer,
    this.onPause,
    this.onResume,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = transfer.state == TransferState.inProgress ||
        transfer.state == TransferState.queued;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // File info row
            Row(
              children: [
                // File type icon
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _categoryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _categoryIcon,
                    color: _categoryColor,
                  ),
                ),
                const SizedBox(width: 12),

                // File name and peer
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transfer.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            transfer.direction == TransferDirection.outgoing
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            size: 14,
                            color: transfer.direction ==
                                    TransferDirection.outgoing
                                ? Colors.orange
                                : Colors.green,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            transfer.peerName ?? transfer.peerId.substring(0, 8),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Action buttons
                if (isActive) ...[
                  if (onPause != null)
                    IconButton(
                      icon: const Icon(Icons.pause, size: 20),
                      onPressed: onPause,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                  if (onResume != null)
                    IconButton(
                      icon: const Icon(Icons.play_arrow, size: 20),
                      onPressed: onResume,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                  if (onCancel != null)
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: onCancel,
                      color: Colors.red,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                    ),
                ] else
                  _StatusChip(state: transfer.state),
              ],
            ),

            // Progress bar (for active transfers)
            if (isActive) ...[
              const SizedBox(height: 12),
              LinearPercentIndicator(
                lineHeight: 6,
                percent: transfer.progress,
                backgroundColor:
                    theme.colorScheme.surfaceContainerHighest,
                progressColor: theme.colorScheme.primary,
                barRadius: const Radius.circular(3),
                padding: EdgeInsets.zero,
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${FileUtils.formatSize(transfer.bytesTransferred)} / ${FileUtils.formatSize(transfer.fileSize)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                  if (transfer.speed > 0)
                    Text(
                      FileUtils.formatSpeed(transfer.speed),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  if (transfer.estimatedTimeRemaining != null)
                    Text(
                      TimeUtils.formatDuration(
                          transfer.estimatedTimeRemaining!),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                ],
              ),
            ],

            // Completed info
            if (transfer.state == TransferState.completed) ...[
              const SizedBox(height: 4),
              Text(
                '${FileUtils.formatSize(transfer.fileSize)} · ${TimeUtils.formatMessageTime(transfer.completedAt ?? transfer.startedAt)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],

            // Error message
            if (transfer.state == TransferState.failed &&
                transfer.errorMessage != null) ...[
              const SizedBox(height: 4),
              Text(
                transfer.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData get _categoryIcon {
    switch (transfer.category) {
      case FileCategory.image:
        return Icons.image;
      case FileCategory.video:
        return Icons.videocam;
      case FileCategory.audio:
        return Icons.audiotrack;
      case FileCategory.document:
        return Icons.description;
      case FileCategory.archive:
        return Icons.archive;
      case FileCategory.other:
        return Icons.insert_drive_file;
    }
  }

  Color get _categoryColor {
    switch (transfer.category) {
      case FileCategory.image:
        return Colors.blue;
      case FileCategory.video:
        return Colors.red;
      case FileCategory.audio:
        return Colors.purple;
      case FileCategory.document:
        return Colors.orange;
      case FileCategory.archive:
        return Colors.teal;
      case FileCategory.other:
        return Colors.grey;
    }
  }
}

class _StatusChip extends StatelessWidget {
  final TransferState state;

  const _StatusChip({required this.state});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (state) {
      TransferState.completed => ('Done', Colors.green, Icons.check_circle),
      TransferState.failed => ('Failed', Colors.red, Icons.error),
      TransferState.cancelled => ('Cancelled', Colors.grey, Icons.cancel),
      TransferState.paused => ('Paused', Colors.orange, Icons.pause_circle),
      _ => ('Pending', Colors.grey, Icons.hourglass_empty),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
