import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/enums.dart';
import '../../core/encryption/encryption_service.dart';
import '../../core/utils/file_utils.dart';
import '../../data/models/file_transfer.dart';
import '../../data/repositories/file_repository.dart';
import '../networking/connection_manager.dart';

/// Handles file transfer with batch, resume, and broadcast support
class FileTransferService {
  final SocketConnectionManager _connectionManager;
  final FileRepository _fileRepository;
  final _uuid = const Uuid();

  // Active transfers tracking
  final Map<String, _ActiveTransfer> _activeTransfers = {};
  final _transferController =
      StreamController<FileTransfer>.broadcast();
  final _batchController =
      StreamController<TransferBatch>.broadcast();

  // Encryption key per peer (negotiated during handshake)
  final Map<String, Uint8List> _peerKeys = {};

  FileTransferService({
    required SocketConnectionManager connectionManager,
    FileRepository? fileRepository,
  })  : _connectionManager = connectionManager,
        _fileRepository = fileRepository ?? FileRepository();

  Stream<FileTransfer> get transferStream => _transferController.stream;
  Stream<TransferBatch> get batchStream => _batchController.stream;

  /// Send a single file to a peer
  Future<FileTransfer> sendFile(
    String filePath,
    String peerId, {
    String? peerName,
    String? chatId,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('File not found', filePath);
    }

    final fileSize = await file.length();
    if (fileSize > AppConstants.maxFileSize) {
      throw Exception('File exceeds maximum size limit');
    }

    final transfer = FileTransfer(
      id: _uuid.v4(),
      fileName: p.basename(filePath),
      filePath: filePath,
      fileSize: fileSize,
      category: FileUtils.categorize(filePath),
      direction: TransferDirection.outgoing,
      state: TransferState.queued,
      peerId: peerId,
      peerName: peerName,
      chatId: chatId,
    );

    await _fileRepository.insertTransfer(transfer);
    _transferController.add(transfer);

    // Send file offer to peer
    await _connectionManager.sendMessage(
      peerId,
      ProtocolMessage(
        type: ProtocolMessageType.fileOffer,
        senderId: _connectionManager.connectedPeerIds.isNotEmpty
            ? peerId
            : '',
        payload: {
          'transferId': transfer.id,
          'fileName': transfer.fileName,
          'fileSize': transfer.fileSize,
          'category': transfer.category.index,
          'chatId': chatId,
        },
      ),
    );

    return transfer;
  }

  /// Send multiple files in a batch
  Future<TransferBatch> sendBatch(
    List<String> filePaths,
    String peerId, {
    String? peerName,
    String? chatId,
  }) async {
    final batchId = _uuid.v4();
    final transfers = <FileTransfer>[];

    for (final path in filePaths) {
      final transfer = await sendFile(
        path,
        peerId,
        peerName: peerName,
        chatId: chatId,
      );
      transfers.add(transfer);
    }

    final batch = TransferBatch(
      id: batchId,
      files: transfers,
      peerId: peerId,
      direction: TransferDirection.outgoing,
    );

    _batchController.add(batch);
    return batch;
  }

  /// Broadcast a file to multiple peers simultaneously
  Future<List<FileTransfer>> broadcastFile(
    String filePath,
    List<String> peerIds, {
    String? chatId,
  }) async {
    final transfers = <FileTransfer>[];
    for (final peerId in peerIds) {
      final transfer = await sendFile(filePath, peerId, chatId: chatId);
      transfers.add(transfer);
    }
    return transfers;
  }

  /// Accept an incoming file transfer
  Future<void> acceptTransfer(String transferId) async {
    final transfer = _activeTransfers[transferId];
    if (transfer == null) return;

    await _connectionManager.sendMessage(
      transfer.peerId,
      ProtocolMessage(
        type: ProtocolMessageType.fileAccept,
        senderId: '',
        payload: {'transferId': transferId},
      ),
    );

    await _fileRepository.updateState(transferId, TransferState.inProgress);
  }

  /// Reject an incoming file transfer
  Future<void> rejectTransfer(String transferId) async {
    final transfer = _activeTransfers[transferId];
    if (transfer == null) return;

    await _connectionManager.sendMessage(
      transfer.peerId,
      ProtocolMessage(
        type: ProtocolMessageType.fileReject,
        senderId: '',
        payload: {'transferId': transferId},
      ),
    );

    await _fileRepository.updateState(transferId, TransferState.cancelled);
    _activeTransfers.remove(transferId);
  }

  /// Handle incoming file offer from a peer
  Future<FileTransfer> handleFileOffer(
    String peerId,
    Map<String, dynamic> payload,
  ) async {
    final appDir = await getApplicationDocumentsDirectory();
    final category = FileCategory.values[payload['category'] as int];
    final categoryDir = p.join(
      appDir.path,
      'NearbyShare',
      FileUtils.categoryFolder(category),
    );
    await Directory(categoryDir).create(recursive: true);

    final destPath = await FileUtils.uniquePath(
      categoryDir,
      payload['fileName'] as String,
    );

    final transfer = FileTransfer(
      id: payload['transferId'] as String,
      fileName: payload['fileName'] as String,
      filePath: destPath,
      fileSize: payload['fileSize'] as int,
      category: category,
      direction: TransferDirection.incoming,
      state: TransferState.queued,
      peerId: peerId,
      chatId: payload['chatId'] as String?,
    );

    await _fileRepository.insertTransfer(transfer);
    _activeTransfers[transfer.id] = _ActiveTransfer(
      transfer: transfer,
      peerId: peerId,
      file: null,
      bytesReceived: 0,
    );

    _transferController.add(transfer);
    return transfer;
  }

  /// Process incoming file chunk
  Future<void> handleFileChunk(
    String peerId,
    Map<String, dynamic> payload,
  ) async {
    final transferId = payload['transferId'] as String;
    final active = _activeTransfers[transferId];
    if (active == null) return;

    // Open file for writing if not already
    active.file ??= File(active.transfer.filePath).openWrite(mode: FileMode.append);

    final chunkData = Uint8List.fromList(
      (payload['data'] as List).cast<int>(),
    );

    // Decrypt chunk if we have a peer key
    final peerKey = _peerKeys[peerId];
    if (peerKey != null && payload['iv'] != null) {
      final iv = Uint8List.fromList((payload['iv'] as List).cast<int>());
      final decrypted = EncryptionService.decryptMessage(chunkData, iv, peerKey);
      active.file!.add(Uint8List.fromList(decrypted.codeUnits));
    } else {
      active.file!.add(chunkData);
    }

    active.bytesReceived += chunkData.length;

    // Calculate speed
    final elapsed =
        DateTime.now().difference(active.transfer.startedAt).inMilliseconds;
    final speed =
        elapsed > 0 ? (active.bytesReceived / elapsed) * 1000 : 0.0;

    // Update progress
    final updated = active.transfer.copyWith(
      bytesTransferred: active.bytesReceived,
      speed: speed,
      state: TransferState.inProgress,
    );
    _transferController.add(updated);

    await _fileRepository.updateProgress(
      transferId,
      bytesTransferred: active.bytesReceived,
      speed: speed,
      state: TransferState.inProgress,
    );
  }

  /// Handle file transfer completion
  Future<void> handleFileComplete(
    String peerId,
    Map<String, dynamic> payload,
  ) async {
    final transferId = payload['transferId'] as String;
    final active = _activeTransfers[transferId];
    if (active == null) return;

    await active.file?.flush();
    await active.file?.close();

    await _fileRepository.updateState(transferId, TransferState.completed);

    final completed = active.transfer.copyWith(
      state: TransferState.completed,
      bytesTransferred: active.transfer.fileSize,
    );
    _transferController.add(completed);
    _activeTransfers.remove(transferId);
  }

  /// Send file data in chunks (called after peer accepts)
  Future<void> startSending(String transferId) async {
    final transfers = await _fileRepository.getActiveTransfers();
    final transfer = transfers.where((t) => t.id == transferId).firstOrNull;
    if (transfer == null) return;

    final file = File(transfer.filePath);
    if (!await file.exists()) {
      await _fileRepository.updateState(
        transferId,
        TransferState.failed,
        errorMessage: 'Source file not found',
      );
      return;
    }

    await _fileRepository.updateState(transferId, TransferState.inProgress);

    final bytes = await file.readAsBytes();
    var offset = transfer.bytesTransferred; // Resume support

    while (offset < bytes.length) {
      final end = (offset + AppConstants.chunkSize).clamp(0, bytes.length);
      final chunk = bytes.sublist(offset, end);

      Map<String, dynamic> payload = {
        'transferId': transferId,
        'offset': offset,
        'data': chunk.toList(),
      };

      // Encrypt chunk if we have a peer key
      final peerKey = _peerKeys[transfer.peerId];
      if (peerKey != null) {
        final encrypted = EncryptionService.encryptMessage(
          String.fromCharCodes(chunk),
          peerKey,
        );
        payload['data'] = encrypted.data.toList();
        payload['iv'] = encrypted.iv.toList();
      }

      await _connectionManager.sendMessage(
        transfer.peerId,
        ProtocolMessage(
          type: ProtocolMessageType.fileChunk,
          senderId: '',
          payload: payload,
        ),
      );

      offset = end;

      final elapsed =
          DateTime.now().difference(transfer.startedAt).inMilliseconds;
      final speed = elapsed > 0 ? (offset / elapsed) * 1000 : 0.0;

      await _fileRepository.updateProgress(
        transferId,
        bytesTransferred: offset,
        speed: speed,
      );

      final updated = transfer.copyWith(
        bytesTransferred: offset,
        speed: speed,
        state: TransferState.inProgress,
      );
      _transferController.add(updated);

      // Small yield to prevent blocking
      await Future<void>.delayed(Duration.zero);
    }

    // Notify completion
    await _connectionManager.sendMessage(
      transfer.peerId,
      ProtocolMessage(
        type: ProtocolMessageType.fileComplete,
        senderId: '',
        payload: {'transferId': transferId},
      ),
    );

    await _fileRepository.updateState(transferId, TransferState.completed);
    _transferController.add(
      transfer.copyWith(
        state: TransferState.completed,
        bytesTransferred: bytes.length,
      ),
    );
  }

  /// Pause a transfer
  Future<void> pauseTransfer(String transferId) async {
    await _fileRepository.updateState(transferId, TransferState.paused);
  }

  /// Resume a paused transfer
  Future<void> resumeTransfer(String transferId) async {
    await startSending(transferId);
  }

  /// Cancel a transfer
  Future<void> cancelTransfer(String transferId) async {
    _activeTransfers.remove(transferId);
    await _fileRepository.updateState(transferId, TransferState.cancelled);
  }

  /// Set encryption key for a peer
  void setPeerKey(String peerId, Uint8List key) {
    _peerKeys[peerId] = key;
  }

  void dispose() {
    _transferController.close();
    _batchController.close();
    for (final active in _activeTransfers.values) {
      active.file?.close();
    }
    _activeTransfers.clear();
  }
}

class _ActiveTransfer {
  final FileTransfer transfer;
  final String peerId;
  IOSink? file;
  int bytesReceived;

  _ActiveTransfer({
    required this.transfer,
    required this.peerId,
    required this.file,
    required this.bytesReceived,
  });
}
