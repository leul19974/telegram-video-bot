import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:mime/mime.dart';
import '../constants/enums.dart';

class FileUtils {
  FileUtils._();

  /// Determine file category based on extension/mime type
  static FileCategory categorize(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    final mime = lookupMimeType(filePath) ?? '';

    if (mime.startsWith('image/') || _imageExtensions.contains(ext)) {
      return FileCategory.image;
    }
    if (mime.startsWith('video/') || _videoExtensions.contains(ext)) {
      return FileCategory.video;
    }
    if (mime.startsWith('audio/') || _audioExtensions.contains(ext)) {
      return FileCategory.audio;
    }
    if (_archiveExtensions.contains(ext)) {
      return FileCategory.archive;
    }
    if (_documentExtensions.contains(ext) || mime.startsWith('text/')) {
      return FileCategory.document;
    }
    return FileCategory.other;
  }

  /// Get the target subdirectory for a file category
  static String categoryFolder(FileCategory category) {
    switch (category) {
      case FileCategory.image:
        return 'Images';
      case FileCategory.video:
        return 'Videos';
      case FileCategory.audio:
        return 'Audio';
      case FileCategory.document:
        return 'Documents';
      case FileCategory.archive:
        return 'Archives';
      case FileCategory.other:
        return 'Other';
    }
  }

  /// Format file size to human-readable string
  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Format transfer speed
  static String formatSpeed(double bytesPerSecond) {
    if (bytesPerSecond < 1024) return '${bytesPerSecond.toStringAsFixed(0)} B/s';
    if (bytesPerSecond < 1024 * 1024) {
      return '${(bytesPerSecond / 1024).toStringAsFixed(1)} KB/s';
    }
    return '${(bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} MB/s';
  }

  /// Get icon data for a file category
  static String categoryIcon(FileCategory category) {
    switch (category) {
      case FileCategory.image:
        return '🖼️';
      case FileCategory.video:
        return '🎬';
      case FileCategory.audio:
        return '🎵';
      case FileCategory.document:
        return '📄';
      case FileCategory.archive:
        return '📦';
      case FileCategory.other:
        return '📎';
    }
  }

  /// Ensure unique file name in directory
  static Future<String> uniquePath(String directory, String fileName) async {
    var path = p.join(directory, fileName);
    if (!await File(path).exists()) return path;

    final name = p.basenameWithoutExtension(fileName);
    final ext = p.extension(fileName);
    var counter = 1;

    while (await File(path).exists()) {
      path = p.join(directory, '$name ($counter)$ext');
      counter++;
    }
    return path;
  }

  static const _imageExtensions = {
    '.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp', '.svg', '.heic', '.heif',
  };

  static const _videoExtensions = {
    '.mp4', '.mkv', '.avi', '.mov', '.wmv', '.flv', '.webm', '.m4v', '.3gp',
  };

  static const _audioExtensions = {
    '.mp3', '.wav', '.aac', '.flac', '.ogg', '.wma', '.m4a', '.opus',
  };

  static const _documentExtensions = {
    '.pdf', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt',
    '.csv', '.rtf', '.odt', '.ods', '.odp', '.md', '.json', '.xml',
  };

  static const _archiveExtensions = {
    '.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.xz',
  };
}
