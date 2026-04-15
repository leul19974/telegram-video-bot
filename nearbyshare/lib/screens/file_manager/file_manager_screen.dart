import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/enums.dart';
import '../../core/utils/file_utils.dart';
import '../../core/utils/time_utils.dart';
import '../../providers/transfer_provider.dart';


class FileManagerScreen extends StatefulWidget {
  const FileManagerScreen({super.key});

  @override
  State<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends State<FileManagerScreen> {
  FileCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransferProvider>().refreshFiles();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransferProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedCategory != null
            ? FileUtils.categoryFolder(_selectedCategory!)
            : 'Files'),
        leading: _selectedCategory != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _selectedCategory = null),
              )
            : null,
      ),
      body: _selectedCategory != null
          ? _buildFileList(context, provider, _selectedCategory!)
          : _buildCategoryGrid(context, provider),
    );
  }

  Widget _buildCategoryGrid(BuildContext context, TransferProvider provider) {
    final theme = Theme.of(context);
    final stats = provider.storageStats;

    return Column(
      children: [
        // Storage summary card
        if (stats != null)
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.storage,
                    size: 40,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Storage Used',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          '${FileUtils.formatSize(stats.totalSize)} · ${stats.fileCount} files',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Category grid
        Expanded(
          child: GridView.count(
            crossAxisCount: 2,
            padding: const EdgeInsets.all(16),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: FileCategory.values.map((category) {
              final files = provider.receivedFiles[category] ?? [];
              final size = stats?.categorySizes[category] ?? 0;

              return _CategoryCard(
                category: category,
                fileCount: files.length,
                totalSize: size,
                onTap: () => setState(() => _selectedCategory = category),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildFileList(
    BuildContext context,
    TransferProvider provider,
    FileCategory category,
  ) {
    final files = provider.receivedFiles[category] ?? [];
    final theme = Theme.of(context);

    if (files.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _getCategoryIcon(category),
              size: 64,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No ${FileUtils.categoryFolder(category).toLowerCase()} yet',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: files.length,
      itemBuilder: (context, index) {
        final file = files[index];
        return Card(
          child: ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _getCategoryColor(category).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getCategoryIcon(category),
                color: _getCategoryColor(category),
              ),
            ),
            title: Text(
              file.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${FileUtils.formatSize(file.size)} · ${TimeUtils.formatMessageTime(file.modifiedAt)}',
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete') {
                  provider.deleteFile(file.path);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'open',
                  child: Text('Open'),
                ),
                const PopupMenuItem(
                  value: 'share',
                  child: Text('Share'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _getCategoryIcon(FileCategory category) {
    switch (category) {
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

  Color _getCategoryColor(FileCategory category) {
    switch (category) {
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

class _CategoryCard extends StatelessWidget {
  final FileCategory category;
  final int fileCount;
  final int totalSize;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.category,
    required this.fileCount,
    required this.totalSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _getColor();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(_getIcon(), color: color, size: 24),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    FileUtils.categoryFolder(category),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '$fileCount files · ${FileUtils.formatSize(totalSize)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIcon() {
    switch (category) {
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

  Color _getColor() {
    switch (category) {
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
