import 'dart:async';
import 'package:flutter/material.dart';
import '../data/models/device.dart';
import '../data/repositories/device_repository.dart';
import '../services/discovery/discovery_service.dart';

/// Manages device discovery state
class DiscoveryProvider extends ChangeNotifier {
  DiscoveryService? _discoveryService;
  final DeviceRepository _deviceRepository;

  List<Device> _nearbyDevices = [];
  List<Device> _trustedDevices = [];
  bool _isDiscovering = false;
  StreamSubscription? _devicesSub;

  DiscoveryProvider({DeviceRepository? deviceRepository})
      : _deviceRepository = deviceRepository ?? DeviceRepository();

  List<Device> get nearbyDevices => _nearbyDevices;
  List<Device> get trustedDevices => _trustedDevices;
  bool get isDiscovering => _isDiscovering;

  void setDiscoveryService(DiscoveryService service) {
    _discoveryService = service;
    _devicesSub?.cancel();
    _devicesSub = service.devicesStream.listen((devices) {
      _nearbyDevices = devices;
      notifyListeners();
    });
  }

  Future<void> startDiscovery() async {
    if (_discoveryService == null || _isDiscovering) return;
    _isDiscovering = true;
    notifyListeners();

    await _discoveryService!.startDiscovery();
  }

  Future<void> stopDiscovery() async {
    if (_discoveryService == null) return;
    _isDiscovering = false;
    await _discoveryService!.stopDiscovery();
    notifyListeners();
  }

  Future<void> loadTrustedDevices() async {
    _trustedDevices = await _deviceRepository.getTrustedDevices();
    notifyListeners();
  }

  Future<void> trustDevice(Device device) async {
    await _deviceRepository.upsertDevice(device.copyWith(isTrusted: true));
    await loadTrustedDevices();
  }

  Future<void> untrustDevice(String deviceId) async {
    await _deviceRepository.setTrusted(deviceId, false);
    await loadTrustedDevices();
  }

  String? get qrData => _discoveryService?.generateQRData();

  Device? parseQR(String data) => DiscoveryService.parseQRData(data);

  @override
  void dispose() {
    _devicesSub?.cancel();
    _discoveryService?.dispose();
    super.dispose();
  }
}
