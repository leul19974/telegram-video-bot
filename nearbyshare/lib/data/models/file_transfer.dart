import '../../core/constants/enums.dart';

class FileTransfer {
  final String id;
  final String fileName;
  final String filePath;
  final int fileSize;
  final FileCategory category;
  final TransferDirection direction;
  final TransferState state;
  final String peerId;
  final String? peerName;
  final int bytesTransferred;
  final double speed; // bytes per second
  final DateTime startedAt;
  final DateTime? completedAt;
  final String? chatId;
  final String? errorMessage;
  final String? checksum;

  FileTransfer({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.fileSize,
    required this.category,
    required this.direction,
    this.state = TransferState.queued,
    required this.peerId,
    this.peerName,
    this.bytesTransferred = 0,
    this.speed = 0,
    DateTime? startedAt,
    this.completedAt,
    this.chatId,
    this.errorMessage,
    this.checksum,
  }) : startedAt = startedAt ?? DateTime.now();

  double get progress =>
      fileSize > 0 ? (bytesTransferred / fileSize).clamp(0.0, 1.0) : 0.0;

  Duration? get estimatedTimeRemaining {
    if (speed <= 0 || bytesTransferred >= fileSize) return null;
    final remaining = fileSize - bytesTransferred;
    return Duration(seconds: (remaining / speed).ceil());
  }

  FileTransfer copyWith({
    String? id,
    String? fileName,
    String? filePath,
    int? fileSize,
    FileCategory? category,
    TransferDirection? direction,
    TransferState? state,
    String? peerId,
    String? peerName,
    int? bytesTransferred,
    double? speed,
    DateTime? startedAt,
    DateTime? completedAt,
    String? chatId,
    String? errorMessage,
    String? checksum,
  }) {
    return FileTransfer(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      fileSize: fileSize ?? this.fileSize,
      category: category ?? this.category,
      direction: direction ?? this.direction,
      state: state ?? this.state,
      peerId: peerId ?? this.peerId,
      peerName: peerName ?? this.peerName,
      bytesTransferred: bytesTransferred ?? this.bytesTransferred,
      speed: speed ?? this.speed,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      chatId: chatId ?? this.chatId,
      errorMessage: errorMessage ?? this.errorMessage,
      checksum: checksum ?? this.checksum,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'file_name': fileName,
        'file_path': filePath,
        'file_size': fileSize,
        'category': category.index,
        'direction': direction.index,
        'state': state.index,
        'peer_id': peerId,
        'peer_name': peerName,
        'bytes_transferred': bytesTransferred,
        'speed': speed,
        'started_at': startedAt.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
        'chat_id': chatId,
        'error_message': errorMessage,
        'checksum': checksum,
      };

  factory FileTransfer.fromMap(Map<String, dynamic> map) => FileTransfer(
        id: map['id'] as String,
        fileName: map['file_name'] as String,
        filePath: map['file_path'] as String,
        fileSize: map['file_size'] as int,
        category: FileCategory.values[map['category'] as int],
        direction: TransferDirection.values[map['direction'] as int],
        state: TransferState.values[map['state'] as int],
        peerId: map['peer_id'] as String,
        peerName: map['peer_name'] as String?,
        bytesTransferred: map['bytes_transferred'] as int? ?? 0,
        speed: (map['speed'] as num?)?.toDouble() ?? 0,
        startedAt: DateTime.parse(map['started_at'] as String),
        completedAt: map['completed_at'] != null
            ? DateTime.parse(map['completed_at'] as String)
            : null,
        chatId: map['chat_id'] as String?,
        errorMessage: map['error_message'] as String?,
        checksum: map['checksum'] as String?,
      );
}

/// Represents a batch of files to transfer
class TransferBatch {
  final String id;
  final List<FileTransfer> files;
  final String peerId;
  final TransferDirection direction;
  final bool isBroadcast;

  TransferBatch({
    required this.id,
    required this.files,
    required this.peerId,
    required this.direction,
    this.isBroadcast = false,
  });

  int get totalSize => files.fold(0, (sum, f) => sum + f.fileSize);
  int get totalTransferred =>
      files.fold(0, (sum, f) => sum + f.bytesTransferred);
  double get progress =>
      totalSize > 0 ? (totalTransferred / totalSize).clamp(0.0, 1.0) : 0.0;
  int get completedFiles =>
      files.where((f) => f.state == TransferState.completed).length;

  bool get isComplete =>
      files.every((f) => f.state == TransferState.completed);
}
