import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/device_models.dart';

class LocalStorageRepository {
  static const String _trustedKey = 'pd_trusted_devices_v1';
  static const String _logsKey = 'pd_connection_logs_v1';
  static const String _prefsKey = 'pd_privacy_prefs_v1';
  static const String _themeKey = 'pd_dark_mode_v1';
  static const String _portKey = 'pd_server_port_v1';

  Future<List<TrustedDevice>> loadTrustedDevices() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_trustedKey);
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => TrustedDevice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTrustedDevices(List<TrustedDevice> devices) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _trustedKey,
      jsonEncode(devices.map((d) => d.toJson()).toList()),
    );
  }

  Future<List<ConnectionLogEntry>> loadLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_logsKey);
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => ConnectionLogEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveLogs(List<ConnectionLogEntry> logs) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = logs.take(100).toList();
    await prefs.setString(
      _logsKey,
      jsonEncode(trimmed.map((l) => l.toJson()).toList()),
    );
  }

  Future<PrivacyPreferences> loadPrivacyPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return const PrivacyPreferences();
    return PrivacyPreferences.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<void> savePrivacyPreferences(PrivacyPreferences value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(value.toJson()));
  }

  Future<bool> loadDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_themeKey) ?? true;
  }

  Future<void> saveDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, isDark);
  }

  Future<int> loadPort() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_portKey) ?? 8765;
  }

  Future<void> savePort(int port) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_portKey, port);
  }
}
