import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../models/device.dart';

class DeviceRepository {
  final DatabaseHelper _db;

  DeviceRepository({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  /// Get all known devices
  Future<List<Device>> getAllDevices() async {
    final db = await _db.database;
    final maps = await db.query('devices', orderBy: 'discovered_at DESC');
    return maps.map(Device.fromMap).toList();
  }

  /// Get trusted devices
  Future<List<Device>> getTrustedDevices() async {
    final db = await _db.database;
    final maps = await db.query(
      'devices',
      where: 'is_trusted = 1',
      orderBy: 'name ASC',
    );
    return maps.map(Device.fromMap).toList();
  }

  /// Get a device by ID
  Future<Device?> getDeviceById(String deviceId) async {
    final db = await _db.database;
    final maps =
        await db.query('devices', where: 'id = ?', whereArgs: [deviceId]);
    if (maps.isEmpty) return null;
    return Device.fromMap(maps.first);
  }

  /// Insert or update a device
  Future<void> upsertDevice(Device device) async {
    final db = await _db.database;
    await db.insert(
      'devices',
      device.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Toggle device trust status
  Future<void> setTrusted(String deviceId, bool trusted) async {
    final db = await _db.database;
    await db.update(
      'devices',
      {'is_trusted': trusted ? 1 : 0},
      where: 'id = ?',
      whereArgs: [deviceId],
    );
  }

  /// Delete a device
  Future<void> deleteDevice(String deviceId) async {
    final db = await _db.database;
    await db.delete('devices', where: 'id = ?', whereArgs: [deviceId]);
  }

  /// Remove all non-trusted devices (cleanup)
  Future<void> removeUntrusted() async {
    final db = await _db.database;
    await db.delete('devices', where: 'is_trusted = 0');
  }
}
