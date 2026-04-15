import 'dart:async';
import 'package:flutter/material.dart';
import '../core/constants/enums.dart';
import '../data/models/file_transfer.dart';
import '../data/repositories/file_repository.dart';
import '../services/file_transfer/file_transfer_service.dart';
import '../services/file_transfer/file_manager_service.dart';

/// Manages file transfer and file management state
class TransferProvider extends ChangeNotifier {
  FileTransferService? _transferService;
  final FileManagerService _fileManager;
  final FileRepository _fileRepository;

  List<FileTransfer> _activeTransfers = [];
  List<FileTransfer> _completedTransfers = [];
  Map<FileCategory, List<FileInfo>> _receivedFiles = {};
  StorageStats? _storageStats;
  StreamSubscription? _transferSub;

  TransferProvider({
    FileManagerService? fileManager,
    FileRepository? fileRepository,
  })  : _fileManager = fileManager ?? FileManagerService(),
        _fileRepository = fileRepository ?? FileRepository();

  List<FileTransfer> get activeTransfers => _activeTransfers;
  List<FileTransfer> get completedTransfers => _completedTransfers;
  Map<FileCategory, List<FileInfo>> get receivedFiles => _receivedFiles;
  StorageStats? get storageStats => _storageStats;

  bool get hasActiveTransfers => _activeTransfers.isNotEmpty;
  int get activeCount => _activeTransfers.length;

  void setTransferService(FileTransferService service) {
    _transferService = service;
    _transferSub?.cancel();
    _transferSub = service.transferStream.listen(_onTransferUpdate);
  }

  Future<void> initialize() async {
    await _fileManager.initialize();
    await refreshTransfers();
    await refreshFiles();
  }

  Future<void> refreshTransfers() async {
    _activeTransfers = await _fileRepository.getActiveTransfers();
    _completedTransfers =
        await _fileRepository.getTransfers(state: TransferState.completed);
    notifyListeners();
  }

  Future<void> refreshFiles() async {
    _receivedFiles = await _fileManager.getReceivedFiles();
    _storageStats = await _fileManager.getStorageStats();
    notifyListeners();
  }

  /// Send a file to a peer
  Future<FileTransfer?> sendFile(
    String filePath,
    String peerId, {
    String? peerName,
    String? chatId,
  }) async {
    if (_transferService == null) return null;
    final transfer = await _transferService!.sendFile(
      filePath,
      peerId,
      peerName: peerName,
      chatId: chatId,
    );
    await refreshTransfers();
    return transfer;
  }

  /// Send multiple files in a batch
  Future<TransferBatch?> sendBatch(
    List<String> filePaths,
    String peerId, {
    String? peerName,
    String? chatId,
  }) async {
    if (_transferService == null) return null;
    return _transferService!.sendBatch(
      filePaths,
      peerId,
      peerName: peerName,
      chatId: chatId,
    );
  }

  /// Broadcast a file to multiple peers
  Future<void> broadcastFile(
    String filePath,
    List<String> peerIds, {
    String? chatId,
  }) async {
    await _transferService?.broadcastFile(filePath, peerIds, chatId: chatId);
    await refreshTransfers();
  }

  /// Accept an incoming transfer
  Future<void> acceptTransfer(String transferId) async {
    await _transferService?.acceptTransfer(transferId);
  }

  /// Reject an incoming transfer
  Future<void> rejectTransfer(String transferId) async {
    await _transferService?.rejectTransfer(transferId);
    await refreshTransfers();
  }

  /// Pause a transfer
  Future<void> pauseTransfer(String transferId) async {
    await _transferService?.pauseTransfer(transferId);
    await refreshTransfers();
  }

  /// Resume a transfer
  Future<void> resumeTransfer(String transferId) async {
    await _transferService?.resumeTransfer(transferId);
  }

  /// Cancel a transfer
  Future<void> cancelTransfer(String transferId) async {
    await _transferService?.cancelTransfer(transferId);
    await refreshTransfers();
  }

  /// Delete a received file
  Future<void> deleteFile(String filePath) async {
    await _fileManager.deleteFile(filePath);
    await refreshFiles();
  }

  /// Get files by category
  Future<List<FileInfo>> getFilesByCategory(FileCategory category) {
    return _fileManager.getFilesByCategory(category);
  }

  void _onTransferUpdate(FileTransfer transfer) {
    // Update in active list
    final activeIdx =
        _activeTransfers.indexWhere((t) => t.id == transfer.id);
    if (transfer.state == TransferState.completed ||
        transfer.state == TransferState.failed ||
        transfer.state == TransferState.cancelled) {
      if (activeIdx != -1) _activeTransfers.removeAt(activeIdx);
      if (transfer.state == TransferState.completed) {
        _completedTransfers.insert(0, transfer);
        // Refresh file list after completion
        refreshFiles();
      }
    } else {
      if (activeIdx != -1) {
        _activeTransfers[activeIdx] = transfer;
      } else {
        _activeTransfers.add(transfer);
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _transferSub?.cancel();
    super.dispose();
  }
}
