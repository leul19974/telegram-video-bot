import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/enums.dart';
import '../../providers/transfer_provider.dart';
import '../../widgets/transfer/transfer_tile.dart';

class TransferScreen extends StatelessWidget {
  const TransferScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransferProvider>();
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Transfers'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Active'),
              Tab(text: 'Completed'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Active transfers
            provider.activeTransfers.isEmpty
                ? _buildEmptyState(
                    theme,
                    Icons.swap_horiz,
                    'No active transfers',
                    'Send or receive files from nearby devices',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: provider.activeTransfers.length,
                    itemBuilder: (context, index) {
                      final transfer = provider.activeTransfers[index];
                      return TransferTile(
                        transfer: transfer,
                        onPause: transfer.state == TransferState.inProgress
                            ? () => provider.pauseTransfer(transfer.id)
                            : null,
                        onResume: transfer.state == TransferState.paused
                            ? () => provider.resumeTransfer(transfer.id)
                            : null,
                        onCancel: () => provider.cancelTransfer(transfer.id),
                      );
                    },
                  ),

            // Completed transfers
            provider.completedTransfers.isEmpty
                ? _buildEmptyState(
                    theme,
                    Icons.check_circle_outline,
                    'No completed transfers',
                    'Completed transfers will appear here',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: provider.completedTransfers.length,
                    itemBuilder: (context, index) {
                      final transfer = provider.completedTransfers[index];
                      return TransferTile(transfer: transfer);
                    },
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    ThemeData theme,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: theme.colorScheme.outline),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}
