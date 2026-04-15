import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../../core/constants/enums.dart' as app_enums;
import '../../data/models/device.dart';

/// Protocol message types
enum ProtocolMessageType {
  discovery,
  handshake,
  handshakeAck,
  fileOffer,
  fileAccept,
  fileReject,
  fileChunk,
  fileComplete,
  chatMessage,
  chatReceipt,
  ping,
  pong,
  disconnect,
}

/// Wire protocol message
class ProtocolMessage {
  final ProtocolMessageType type;
  final String senderId;
  final Map<String, dynamic> payload;
  final DateTime timestamp;

  ProtocolMessage({
    required this.type,
    required this.senderId,
    required this.payload,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'type': type.index,
        'senderId': senderId,
        'payload': payload,
        'timestamp': timestamp.toIso8601String(),
      };

  factory ProtocolMessage.fromJson(Map<String, dynamic> json) =>
      ProtocolMessage(
        type: ProtocolMessageType.values[json['type'] as int],
        senderId: json['senderId'] as String,
        payload: Map<String, dynamic>.from(json['payload'] as Map),
        timestamp: DateTime.parse(json['timestamp'] as String),
      );

  Uint8List encode() {
    final jsonStr = jsonEncode(toJson());
    final bytes = utf8.encode(jsonStr);
    // Length-prefixed framing: 4 bytes for length + payload
    final length = bytes.length;
    final frame = Uint8List(4 + length);
    frame[0] = (length >> 24) & 0xFF;
    frame[1] = (length >> 16) & 0xFF;
    frame[2] = (length >> 8) & 0xFF;
    frame[3] = length & 0xFF;
    frame.setRange(4, 4 + length, bytes);
    return frame;
  }

  static ProtocolMessage? decode(Uint8List data) {
    if (data.length < 4) return null;
    final length =
        (data[0] << 24) | (data[1] << 16) | (data[2] << 8) | data[3];
    if (data.length < 4 + length) return null;
    final jsonStr = utf8.decode(data.sublist(4, 4 + length));
    return ProtocolMessage.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>);
  }
}

/// Callback typedef for incoming messages
typedef OnMessageReceived = void Function(
    String peerId, ProtocolMessage message);
typedef OnPeerConnected = void Function(Device device);
typedef OnPeerDisconnected = void Function(String peerId);

/// Abstract connection interface for platform-specific implementations
abstract class ConnectionProvider {
  Future<void> startAdvertising(String deviceName, String deviceId);
  Future<void> startDiscovery();
  Future<void> stopAdvertising();
  Future<void> stopDiscovery();
  Future<void> connectToPeer(String peerId);
  Future<void> disconnectFromPeer(String peerId);
  Future<void> sendMessage(String peerId, ProtocolMessage message);
  Future<void> broadcastMessage(ProtocolMessage message);
  void dispose();

  OnMessageReceived? onMessageReceived;
  OnPeerConnected? onPeerConnected;
  OnPeerDisconnected? onPeerDisconnected;
}

/// TCP Socket-based connection manager (cross-platform fallback / WebRTC data channel analog)
class SocketConnectionManager implements ConnectionProvider {
  final String _deviceId;
  final String _deviceName;
  ServerSocket? _server;
  final Map<String, Socket> _peers = {};
  final Map<String, Uint8List> _buffers = {};

  @override
  OnMessageReceived? onMessageReceived;
  @override
  OnPeerConnected? onPeerConnected;
  @override
  OnPeerDisconnected? onPeerDisconnected;

  SocketConnectionManager({
    required String deviceId,
    required String deviceName,
  })  : _deviceId = deviceId,
        _deviceName = deviceName;

  @override
  Future<void> startAdvertising(String deviceName, String deviceId) async {
    _server = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    _server!.listen(_handleIncomingConnection);
  }

  int? get port => _server?.port;

  void _handleIncomingConnection(Socket socket) {
    final peerId = '${socket.remoteAddress.address}:${socket.remotePort}';
    _peers[peerId] = socket;
    _buffers[peerId] = Uint8List(0);

    socket.listen(
      (data) => _onData(peerId, Uint8List.fromList(data)),
      onDone: () => _onDisconnected(peerId),
      onError: (_) => _onDisconnected(peerId),
    );
  }

  void _onData(String peerId, Uint8List data) {
    // Accumulate buffer
    final existing = _buffers[peerId] ?? Uint8List(0);
    final combined = Uint8List(existing.length + data.length);
    combined.setRange(0, existing.length, existing);
    combined.setRange(existing.length, combined.length, data);
    _buffers[peerId] = combined;

    // Try to decode complete messages
    while (_buffers[peerId]!.length >= 4) {
      final buf = _buffers[peerId]!;
      final length =
          (buf[0] << 24) | (buf[1] << 16) | (buf[2] << 8) | buf[3];
      if (buf.length < 4 + length) break;

      final message = ProtocolMessage.decode(buf);
      if (message != null) {
        // Handle handshake to register proper peer ID
        if (message.type == ProtocolMessageType.handshake) {
          final actualId = message.senderId;
          final socket = _peers.remove(peerId);
          if (socket != null) {
            _peers[actualId] = socket;
            _buffers[actualId] = buf.sublist(4 + length);
            _buffers.remove(peerId);

            final device = Device(
              id: actualId,
              name: message.payload['name'] as String? ?? 'Unknown',
              platform: app_enums.DevicePlatform.values[
                  message.payload['platform'] as int? ?? 2],
            );
            onPeerConnected?.call(device);

            // Send handshake ack
            sendMessage(
              actualId,
              ProtocolMessage(
                type: ProtocolMessageType.handshakeAck,
                senderId: _deviceId,
                payload: {
                  'name': _deviceName,
                  'platform': _getPlatformIndex(),
                },
              ),
            );
            continue;
          }
        }

        onMessageReceived?.call(peerId, message);
        _buffers[peerId] = buf.sublist(4 + length);
      } else {
        break;
      }
    }
  }

  void _onDisconnected(String peerId) {
    _peers.remove(peerId);
    _buffers.remove(peerId);
    onPeerDisconnected?.call(peerId);
  }

  @override
  Future<void> startDiscovery() async {
    // For TCP-based discovery, we use UDP broadcast
    // In production, this would be replaced by mDNS or Wi-Fi Direct
  }

  @override
  Future<void> stopAdvertising() async {
    await _server?.close();
    _server = null;
  }

  @override
  Future<void> stopDiscovery() async {}

  @override
  Future<void> connectToPeer(String peerId) async {
    // peerId is expected to be "ip:port" for direct TCP connection
    final parts = peerId.split(':');
    if (parts.length != 2) return;

    final socket = await Socket.connect(parts[0], int.parse(parts[1]));
    _peers[peerId] = socket;
    _buffers[peerId] = Uint8List(0);

    socket.listen(
      (data) => _onData(peerId, Uint8List.fromList(data)),
      onDone: () => _onDisconnected(peerId),
      onError: (_) => _onDisconnected(peerId),
    );

    // Send handshake
    await sendMessage(
      peerId,
      ProtocolMessage(
        type: ProtocolMessageType.handshake,
        senderId: _deviceId,
        payload: {
          'name': _deviceName,
          'platform': _getPlatformIndex(),
        },
      ),
    );
  }

  @override
  Future<void> disconnectFromPeer(String peerId) async {
    await sendMessage(
      peerId,
      ProtocolMessage(
        type: ProtocolMessageType.disconnect,
        senderId: _deviceId,
        payload: {},
      ),
    );
    await _peers[peerId]?.close();
    _peers.remove(peerId);
    _buffers.remove(peerId);
  }

  @override
  Future<void> sendMessage(String peerId, ProtocolMessage message) async {
    final socket = _peers[peerId];
    if (socket == null) return;
    socket.add(message.encode());
    await socket.flush();
  }

  @override
  Future<void> broadcastMessage(ProtocolMessage message) async {
    final encoded = message.encode();
    for (final socket in _peers.values) {
      socket.add(encoded);
      await socket.flush();
    }
  }

  List<String> get connectedPeerIds => _peers.keys.toList();

  bool isConnected(String peerId) => _peers.containsKey(peerId);

  @override
  void dispose() {
    for (final socket in _peers.values) {
      socket.close();
    }
    _peers.clear();
    _buffers.clear();
    _server?.close();
  }

  int _getPlatformIndex() {
    if (Platform.isAndroid) return app_enums.DevicePlatform.android.index;
    if (Platform.isIOS) return app_enums.DevicePlatform.ios.index;
    return app_enums.DevicePlatform.unknown.index;
  }
}
