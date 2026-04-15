import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../../core/constants/enums.dart';
import '../../data/models/device.dart';

/// Handles device discovery via UDP broadcast and QR codes
class DiscoveryService {
  static const int _broadcastPort = 42420;
  static const String _discoveryPrefix = 'NEARBYSHARE_DISCOVER';
  static const Duration _broadcastInterval = Duration(seconds: 2);
  static const Duration _deviceTimeout = Duration(seconds: 10);

  final String deviceId;
  final String deviceName;
  final int serverPort;

  RawDatagramSocket? _socket;
  Timer? _broadcastTimer;
  Timer? _cleanupTimer;
  final Map<String, _DiscoveredDevice> _discovered = {};
  final _devicesController = StreamController<List<Device>>.broadcast();
  bool _isRunning = false;

  DiscoveryService({
    required this.deviceId,
    required this.deviceName,
    required this.serverPort,
  });

  Stream<List<Device>> get devicesStream => _devicesController.stream;

  List<Device> get discoveredDevices =>
      _discovered.values.map((d) => d.device).toList();

  bool get isRunning => _isRunning;

  /// Start broadcasting presence and listening for peers
  Future<void> startDiscovery() async {
    if (_isRunning) return;
    _isRunning = true;

    _socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      _broadcastPort,
      reuseAddress: true,
    );
    _socket!.broadcastEnabled = true;
    _socket!.listen(_handleDatagram);

    // Periodically broadcast our presence
    _broadcastTimer = Timer.periodic(_broadcastInterval, (_) => _broadcast());
    _broadcast(); // Broadcast immediately

    // Periodically clean up stale devices
    _cleanupTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _cleanupStale(),
    );
  }

  /// Stop discovery
  Future<void> stopDiscovery() async {
    _isRunning = false;
    _broadcastTimer?.cancel();
    _cleanupTimer?.cancel();
    _socket?.close();
    _socket = null;
    _discovered.clear();
    _devicesController.add([]);
  }

  void _broadcast() {
    if (_socket == null) return;

    final payload = jsonEncode({
      'prefix': _discoveryPrefix,
      'id': deviceId,
      'name': deviceName,
      'port': serverPort,
      'platform': _getPlatformIndex(),
      'timestamp': DateTime.now().toIso8601String(),
    });

    _socket!.send(
      utf8.encode(payload),
      InternetAddress('255.255.255.255'),
      _broadcastPort,
    );
  }

  void _handleDatagram(RawSocketEvent event) {
    if (event != RawSocketEvent.read) return;
    final datagram = _socket?.receive();
    if (datagram == null) return;

    try {
      final data = jsonDecode(utf8.decode(datagram.data)) as Map<String, dynamic>;
      if (data['prefix'] != _discoveryPrefix) return;

      final peerId = data['id'] as String;
      if (peerId == deviceId) return; // Ignore self

      final device = Device(
        id: peerId,
        name: data['name'] as String,
        platform: DevicePlatform.values[data['platform'] as int? ?? 2],
        ipAddress: datagram.address.address,
        port: data['port'] as int,
      );

      final isNew = !_discovered.containsKey(peerId);
      _discovered[peerId] = _DiscoveredDevice(
        device: device,
        lastSeen: DateTime.now(),
      );

      if (isNew) {
        _devicesController.add(discoveredDevices);
      }
    } catch (_) {
      // Ignore malformed packets
    }
  }

  void _cleanupStale() {
    final now = DateTime.now();
    final stale = <String>[];

    for (final entry in _discovered.entries) {
      if (now.difference(entry.value.lastSeen) > _deviceTimeout) {
        stale.add(entry.key);
      }
    }

    if (stale.isNotEmpty) {
      for (final id in stale) {
        _discovered.remove(id);
      }
      _devicesController.add(discoveredDevices);
    }
  }

  /// Generate QR code data for manual pairing
  String generateQRData() {
    return jsonEncode({
      'prefix': _discoveryPrefix,
      'id': deviceId,
      'name': deviceName,
      'port': serverPort,
      'platform': _getPlatformIndex(),
    });
  }

  /// Parse QR code data and return a Device
  static Device? parseQRData(String data) {
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      if (json['prefix'] != _discoveryPrefix) return null;

      return Device(
        id: json['id'] as String,
        name: json['name'] as String,
        platform: DevicePlatform.values[json['platform'] as int? ?? 2],
        port: json['port'] as int,
      );
    } catch (_) {
      return null;
    }
  }

  int _getPlatformIndex() {
    if (Platform.isAndroid) return DevicePlatform.android.index;
    if (Platform.isIOS) return DevicePlatform.ios.index;
    return DevicePlatform.unknown.index;
  }

  void dispose() {
    stopDiscovery();
    _devicesController.close();
  }
}

class _DiscoveredDevice {
  final Device device;
  final DateTime lastSeen;

  _DiscoveredDevice({required this.device, required this.lastSeen});
}
