import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../core/theme/app_theme.dart';

/// Root app provider: theme, device identity, settings
class AppProvider extends ChangeNotifier {
  static const _keyThemeMode = 'theme_mode';
  static const _keyAccentColor = 'accent_color';
  static const _keyDeviceId = 'device_id';
  static const _keyDeviceName = 'device_name';

  ThemeMode _themeMode = ThemeMode.system;
  Color _accentColor = AppTheme.primaryColor;
  late String _deviceId;
  late String _deviceName;
  bool _initialized = false;

  ThemeMode get themeMode => _themeMode;
  Color get accentColor => _accentColor;
  String get deviceId => _deviceId;
  String get deviceName => _deviceName;
  bool get isInitialized => _initialized;

  ThemeData get lightTheme => AppTheme.lightTheme(seedColor: _accentColor);
  ThemeData get darkTheme => AppTheme.darkTheme(seedColor: _accentColor);

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    // Theme
    final modeIndex = prefs.getInt(_keyThemeMode) ?? 0;
    _themeMode = ThemeMode.values[modeIndex];

    final colorValue = prefs.getInt(_keyAccentColor);
    if (colorValue != null) _accentColor = Color(colorValue);

    // Device identity
    _deviceId = prefs.getString(_keyDeviceId) ?? const Uuid().v4();
    await prefs.setString(_keyDeviceId, _deviceId);

    _deviceName = prefs.getString(_keyDeviceName) ?? await _getDefaultName();
    await prefs.setString(_keyDeviceName, _deviceName);

    _initialized = true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyThemeMode, mode.index);
    notifyListeners();
  }

  Future<void> setAccentColor(Color color) async {
    _accentColor = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyAccentColor, color.toARGB32());
    notifyListeners();
  }

  Future<void> setDeviceName(String name) async {
    _deviceName = name;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDeviceName, name);
    notifyListeners();
  }

  Future<String> _getDefaultName() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final info = await deviceInfo.androidInfo;
        return info.model;
      } else if (Platform.isIOS) {
        final info = await deviceInfo.iosInfo;
        return info.name;
      }
    } catch (_) {}
    return 'My Device';
  }
}
