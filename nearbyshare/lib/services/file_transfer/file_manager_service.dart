import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/constants/enums.dart';
import '../../core/utils/file_utils.dart';
import '../../data/repositories/file_repository.dart';

/// Manages received files with auto-sorting by category
class FileManagerService {
  final FileRepository _fileRepository;
  String? _baseDir;

  FileManagerService({FileRepository? fileRepository})
      : _fileRepository = fileRepository ?? FileRepository();

  /// Initialize the file storage directories
  Future<void> initialize() async {
    final appDir = await getApplicationDocumentsDirectory();
    _baseDir = p.join(appDir.path, 'NearbyShare');

    // Create category directories
    for (final category in FileCategory.values) {
      final dir = Directory(
        p.join(_baseDir!, FileUtils.categoryFolder(category)),
      );
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
    }
  }

  String get baseDir => _baseDir ?? '';

  /// Get directory path for a file category
  String getCategoryDir(FileCategory category) {
    return p.join(_baseDir!, FileUtils.categoryFolder(category));
  }

  /// Auto-sort a received file into the correct category folder
  Future<String> sortFile(String filePath) async {
    final category = FileUtils.categorize(filePath);
    final targetDir = getCategoryDir(category);
    await Directory(targetDir).create(recursive: true);

    final targetPath = await FileUtils.uniquePath(
      targetDir,
      p.basename(filePath),
    );

    final file = File(filePath);
    if (await file.exists()) {
      await file.rename(targetPath);
    }
    return targetPath;
  }

  /// Get all received files grouped by category
  Future<Map<FileCategory, List<FileInfo>>> getReceivedFiles() async {
    final result = <FileCategory, List<FileInfo>>{};

    for (final category in FileCategory.values) {
      final dir = Directory(getCategoryDir(category));
      final files = <FileInfo>[];

      if (await dir.exists()) {
        await for (final entity in dir.list()) {
          if (entity is File) {
            final stat = await entity.stat();
            files.add(FileInfo(
              path: entity.path,
              name: p.basename(entity.path),
              size: stat.size,
              category: category,
              modifiedAt: stat.modified,
            ));
          }
        }
      }

      files.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
      result[category] = files;
    }

    return result;
  }

  /// Get files for a specific category
  Future<List<FileInfo>> getFilesByCategory(FileCategory category) async {
    final dir = Directory(getCategoryDir(category));
    final files = <FileInfo>[];

    if (await dir.exists()) {
      await for (final entity in dir.list()) {
        if (entity is File) {
          final stat = await entity.stat();
          files.add(FileInfo(
            path: entity.path,
            name: p.basename(entity.path),
            size: stat.size,
            category: category,
            modifiedAt: stat.modified,
          ));
        }
      }
    }

    files.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return files;
  }

  /// Get storage usage stats
  Future<StorageStats> getStorageStats() async {
    var totalSize = 0;
    var fileCount = 0;
    final categorySizes = <FileCategory, int>{};

    for (final category in FileCategory.values) {
      final dir = Directory(getCategoryDir(category));
      var catSize = 0;

      if (await dir.exists()) {
        await for (final entity in dir.list(recursive: true)) {
          if (entity is File) {
            final stat = await entity.stat();
            catSize += stat.size;
            fileCount++;
          }
        }
      }

      categorySizes[category] = catSize;
      totalSize += catSize;
    }

    return StorageStats(
      totalSize: totalSize,
      fileCount: fileCount,
      categorySizes: categorySizes,
    );
  }

  /// Delete a file
  Future<bool> deleteFile(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
      return true;
    }
    return false;
  }

  /// Get transfer history/stats
  Future<TransferStats> getTransferStats() {
    return _fileRepository.getStats();
  }
}

/// Lightweight file info for UI display
class FileInfo {
  final String path;
  final String name;
  final int size;
  final FileCategory category;
  final DateTime modifiedAt;

  FileInfo({
    required this.path,
    required this.name,
    required this.size,
    required this.category,
    required this.modifiedAt,
  });
}

/// Storage usage statistics
class StorageStats {
  final int totalSize;
  final int fileCount;
  final Map<FileCategory, int> categorySizes;

  StorageStats({
    required this.totalSize,
    required this.fileCount,
    required this.categorySizes,
  });
}
