import 'dart:async';
import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _method =
      MethodChannel('com.privatedroid.companion/native');
  static const EventChannel _events =
      EventChannel('com.privatedroid.companion/events');

  Stream<dynamic>? _eventStream;

  Stream<dynamic> get events => _eventStream ??= _events.receiveBroadcastStream();

  Future<Map<String, dynamic>> getDeviceStatus() async {
    final res = await _method.invokeMapMethod<String, dynamic>('getDeviceStatus');
    return res ?? <String, dynamic>{};
  }

  Future<bool> requestScreenCapture() async =>
      await _method.invokeMethod<bool>('requestScreenCapture') ?? false;

  Future<void> stopScreenCapture() async {
    await _method.invokeMethod<bool>('stopScreenCapture');
  }

  Future<void> setMirrorControl(String action, String quality) async {
    await _method.invokeMethod<bool>('setMirrorControl', {
      'action': action,
      'quality': quality,
    });
  }

  Future<List<Map<String, dynamic>>> getInstalledApps() async {
    final list = await _method.invokeListMethod<Map<dynamic, dynamic>>('getInstalledApps');
    if (list == null) return [];
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<bool> launchApp(String packageName) async =>
      await _method.invokeMethod<bool>('launchApp', {'packageName': packageName}) ?? false;

  Future<void> performTap(double x, double y) async {
    await _method.invokeMethod('performTap', {'x': x, 'y': y});
  }

  Future<void> performSwipe(
    double x1,
    double y1,
    double x2,
    double y2,
    int durationMs,
  ) async {
    await _method.invokeMethod('performSwipe', {
      'x1': x1,
      'y1': y1,
      'x2': x2,
      'y2': y2,
      'durationMs': durationMs,
    });
  }

  Future<void> performSystemKey(String action) async {
    await _method.invokeMethod('performSystemKey', {'action': action});
  }

  Future<void> performTextInput(String text) async {
    await _method.invokeMethod('performTextInput', {'text': text});
  }

  Future<void> dismissNotification(String id) async {
    await _method.invokeMethod('dismissNotification', {'id': id});
  }

  Future<void> openAccessibilitySettings() async {
    await _method.invokeMethod('openAccessibilitySettings');
  }

  Future<void> openNotificationSettings() async {
    await _method.invokeMethod('openNotificationSettings');
  }

  Future<String?> openSafFolderPicker() async =>
      await _method.invokeMethod<String>('openSafFolderPicker');

  Future<List<Map<String, dynamic>>> listSafFiles() async {
    final list = await _method.invokeListMethod<Map<dynamic, dynamic>>('listSafFiles');
    if (list == null) return [];
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<String?> readSafFileBase64(String uri) async =>
      await _method.invokeMethod<String>('readSafFileBase64', {'uri': uri});

  Future<bool> writeSafFileBase64(String fileName, String base64Data) async =>
      await _method.invokeMethod<bool>('writeSafFileBase64', {
        'fileName': fileName,
        'base64Data': base64Data,
      }) ??
      false;
}
