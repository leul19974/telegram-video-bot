import '../database/database_helper.dart';
import '../models/file_transfer.dart';
import '../../core/constants/enums.dart';

class FileRepository {
  final DatabaseHelper _db;

  FileRepository({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  /// Get all transfers optionally filtered by state
  Future<List<FileTransfer>> getTransfers({TransferState? state}) async {
    final db = await _db.database;
    final maps = await db.query(
      'file_transfers',
      where: state != null ? 'state = ?' : null,
      whereArgs: state != null ? [state.index] : null,
      orderBy: 'started_at DESC',
    );
    return maps.map(FileTransfer.fromMap).toList();
  }

  /// Get active transfers (in-progress or queued)
  Future<List<FileTransfer>> getActiveTransfers() async {
    final db = await _db.database;
    final maps = await db.query(
      'file_transfers',
      where: 'state IN (?, ?)',
      whereArgs: [TransferState.queued.index, TransferState.inProgress.index],
      orderBy: 'started_at ASC',
    );
    return maps.map(FileTransfer.fromMap).toList();
  }

  /// Get transfers for a specific peer
  Future<List<FileTransfer>> getTransfersByPeer(String peerId) async {
    final db = await _db.database;
    final maps = await db.query(
      'file_transfers',
      where: 'peer_id = ?',
      whereArgs: [peerId],
      orderBy: 'started_at DESC',
    );
    return maps.map(FileTransfer.fromMap).toList();
  }

  /// Get received files grouped by category
  Future<Map<FileCategory, List<FileTransfer>>> getReceivedByCategory() async {
    final db = await _db.database;
    final maps = await db.query(
      'file_transfers',
      where: 'direction = ? AND state = ?',
      whereArgs: [
        TransferDirection.incoming.index,
        TransferState.completed.index,
      ],
      orderBy: 'started_at DESC',
    );

    final result = <FileCategory, List<FileTransfer>>{};
    for (final category in FileCategory.values) {
      result[category] = [];
    }
    for (final map in maps) {
      final transfer = FileTransfer.fromMap(map);
      result[transfer.category]!.add(transfer);
    }
    return result;
  }

  /// Insert a new transfer record
  Future<void> insertTransfer(FileTransfer transfer) async {
    final db = await _db.database;
    await db.insert('file_transfers', transfer.toMap());
  }

  /// Update transfer progress
  Future<void> updateProgress(
    String transferId, {
    required int bytesTransferred,
    required double speed,
    TransferState? state,
  }) async {
    final db = await _db.database;
    final updates = <String, dynamic>{
      'bytes_transferred': bytesTransferred,
      'speed': speed,
    };
    if (state != null) {
      updates['state'] = state.index;
      if (state == TransferState.completed) {
        updates['completed_at'] = DateTime.now().toIso8601String();
      }
    }
    await db.update(
      'file_transfers',
      updates,
      where: 'id = ?',
      whereArgs: [transferId],
    );
  }

  /// Update transfer state
  Future<void> updateState(String transferId, TransferState state,
      {String? errorMessage}) async {
    final db = await _db.database;
    final updates = <String, dynamic>{'state': state.index};
    if (errorMessage != null) updates['error_message'] = errorMessage;
    if (state == TransferState.completed) {
      updates['completed_at'] = DateTime.now().toIso8601String();
    }
    await db.update(
      'file_transfers',
      updates,
      where: 'id = ?',
      whereArgs: [transferId],
    );
  }

  /// Delete a transfer record
  Future<void> deleteTransfer(String transferId) async {
    final db = await _db.database;
    await db.delete('file_transfers', where: 'id = ?', whereArgs: [transferId]);
  }

  /// Get transfer stats
  Future<TransferStats> getStats() async {
    final db = await _db.database;
    final sent = await db.rawQuery(
      'SELECT COUNT(*) as count, COALESCE(SUM(file_size), 0) as total '
      'FROM file_transfers WHERE direction = ? AND state = ?',
      [TransferDirection.outgoing.index, TransferState.completed.index],
    );
    final received = await db.rawQuery(
      'SELECT COUNT(*) as count, COALESCE(SUM(file_size), 0) as total '
      'FROM file_transfers WHERE direction = ? AND state = ?',
      [TransferDirection.incoming.index, TransferState.completed.index],
    );

    return TransferStats(
      filesSent: (sent.first['count'] as int?) ?? 0,
      filesReceived: (received.first['count'] as int?) ?? 0,
      bytesSent: (sent.first['total'] as int?) ?? 0,
      bytesReceived: (received.first['total'] as int?) ?? 0,
    );
  }
}

class TransferStats {
  final int filesSent;
  final int filesReceived;
  final int bytesSent;
  final int bytesReceived;

  TransferStats({
    required this.filesSent,
    required this.filesReceived,
    required this.bytesSent,
    required this.bytesReceived,
  });

  int get totalFiles => filesSent + filesReceived;
  int get totalBytes => bytesSent + bytesReceived;
}
