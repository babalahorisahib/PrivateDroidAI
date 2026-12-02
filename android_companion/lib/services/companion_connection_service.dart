import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/native_bridge.dart';

class TrustedComputer {
  const TrustedComputer({
    required this.desktopName,
    required this.host,
    required this.port,
    required this.deviceId,
    required this.trustedToken,
  });

  final String desktopName;
  final String host;
  final int port;
  final String deviceId;
  final String trustedToken;

  Map<String, dynamic> toJson() => {
        'desktopName': desktopName,
        'host': host,
        'port': port,
        'deviceId': deviceId,
        'trustedToken': trustedToken,
      };

  factory TrustedComputer.fromJson(Map<String, dynamic> json) =>
      TrustedComputer(
        desktopName: json['desktopName'] as String,
        host: json['host'] as String,
        port: (json['port'] as num).toInt(),
        deviceId: json['deviceId'] as String,
        trustedToken: json['trustedToken'] as String,
      );
}

class CompanionState {
  const CompanionState({
    this.isConnected = false,
    this.isSharingScreen = false,
    this.clipboardSyncEnabled = false,
    this.notificationSyncEnabled = false,
    this.statusText = 'Not connected to any Windows PC',
    this.trustedComputer,
    this.deviceStatus = const {},
  });

  final bool isConnected;
  final bool isSharingScreen;
  final bool clipboardSyncEnabled;
  final bool notificationSyncEnabled;
  final String statusText;
  final TrustedComputer? trustedComputer;
  final Map<String, dynamic> deviceStatus;

  CompanionState copyWith({
    bool? isConnected,
    bool? isSharingScreen,
    bool? clipboardSyncEnabled,
    bool? notificationSyncEnabled,
    String? statusText,
    TrustedComputer? trustedComputer,
    bool clearTrusted = false,
    Map<String, dynamic>? deviceStatus,
  }) {
    return CompanionState(
      isConnected: isConnected ?? this.isConnected,
      isSharingScreen: isSharingScreen ?? this.isSharingScreen,
      clipboardSyncEnabled: clipboardSyncEnabled ?? this.clipboardSyncEnabled,
      notificationSyncEnabled:
          notificationSyncEnabled ?? this.notificationSyncEnabled,
      statusText: statusText ?? this.statusText,
      trustedComputer:
          clearTrusted ? null : (trustedComputer ?? this.trustedComputer),
      deviceStatus: deviceStatus ?? this.deviceStatus,
    );
  }
}

final companionControllerProvider =
    NotifierProvider<CompanionController, CompanionState>(
        CompanionController.new);

class CompanionController extends Notifier<CompanionState> {
  static const String _trustedKey = 'pd_trusted_pc_v1';
  final NativeBridge native = NativeBridge();
  WebSocket? _socket;
  StreamSubscription<dynamic>? _nativeEventsSub;
  Map<String, dynamic>? _pendingQrPayload;

  @override
  CompanionState build() {
    ref.onDispose(() {
      _nativeEventsSub?.cancel();
      _socket?.close();
    });
    Future.microtask(_init);
    return const CompanionState();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_trustedKey);
    if (raw != null) {
      final pc = TrustedComputer.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      state = state.copyWith(
        trustedComputer: pc,
        statusText: 'Trusted PC saved: ${pc.desktopName}',
      );
    }

    _nativeEventsSub = native.events.listen((event) {
      if (event is Map) {
        final type = event['type'];
        if (type == 'frame' && _socket != null && _socket!.readyState == WebSocket.open) {
          final bytes = event['bytes'];
          if (bytes is Uint8List) {
            _socket!.add(bytes);
          }
        } else if (type == 'notification' && state.notificationSyncEnabled) {
          _sendJson({
            'type': 'notification_event',
            'id': event['id'],
            'packageName': event['packageName'],
            'appName': event['appName'],
            'title': event['title'],
            'preview': event['preview'],
            'timestamp': event['timestamp'],
          });
        }
      }
    });

    await refreshDeviceStatus();
  }

  Future<void> refreshDeviceStatus() async {
    try {
      final status = await native.getDeviceStatus();
      state = state.copyWith(deviceStatus: status);
      if (state.isConnected) {
        _sendJson({'type': 'device_status', ...status});
      }
    } catch (_) {}
  }

  Future<void> pairWithQrPayload(String qrRaw) async {
    final payload = jsonDecode(qrRaw) as Map<String, dynamic>;
    _pendingQrPayload = payload;

    final host = payload['host'] as String;
    final port = (payload['port'] as num).toInt();
    final token = payload['token'] as String;
    final challenge = payload['challenge'] as String;

    final challengeResponse =
        sha256.convert(utf8.encode('$token:$challenge')).toString();

    await _connectSocket(host, port);
    final status = await native.getDeviceStatus();
    state = state.copyWith(deviceStatus: status);

    _sendJson({
      'type': 'pair_request',
      'token': token,
      'challengeResponse': challengeResponse,
      'deviceName': status['deviceName'] ?? 'Android Phone',
      'manufacturer': status['manufacturer'] ?? 'Android',
      'model': status['model'] ?? 'Phone',
      'androidVersion': status['androidVersion'] ?? '-',
    });
  }

  Future<void> reconnectTrusted() async {
    final pc = state.trustedComputer;
    if (pc == null) return;
    await _connectSocket(pc.host, pc.port);
    _sendJson({
      'type': 'trusted_reconnect',
      'deviceId': pc.deviceId,
      'trustedToken': pc.trustedToken,
    });
  }

  Future<void> _connectSocket(String host, int port) async {
    await _socket?.close();
    state = state.copyWith(statusText: 'Connecting to $host:$port...');
    _socket = await WebSocket.connect('ws://$host:$port/ws');
    _socket!.listen(
      (dynamic data) {
        if (data is String) {
          _handleDesktopMessage(jsonDecode(data) as Map<String, dynamic>);
        }
      },
      onDone: () {
        native.stopScreenCapture();
        state = state.copyWith(
          isConnected: false,
          isSharingScreen: false,
          statusText: 'Disconnected from PC',
        );
      },
      onError: (e) {
        state = state.copyWith(
          isConnected: false,
          isSharingScreen: false,
          statusText: 'Connection error: $e',
        );
      },
    );
  }

  Future<void> _handleDesktopMessage(Map<String, dynamic> msg) async {
    switch (msg['type']) {
      case 'pair_confirmed':
        final desktopName = (msg['desktopName'] as String?) ??
            (_pendingQrPayload?['desktop'] as String?) ??
            'Windows PC';
        final deviceId = msg['deviceId'] as String;
        final trustedToken = (msg['trustedToken'] as String?) ??
            state.trustedComputer?.trustedToken ??
            '';
        final host = (_pendingQrPayload?['host'] as String?) ??
            state.trustedComputer?.host ??
            '';
        final port = (_pendingQrPayload?['port'] as num?)?.toInt() ??
            state.trustedComputer?.port ??
            8765;

        final pc = TrustedComputer(
          desktopName: desktopName,
          host: host,
          port: port,
          deviceId: deviceId,
          trustedToken: trustedToken,
        );
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_trustedKey, jsonEncode(pc.toJson()));

        state = state.copyWith(
          isConnected: true,
          trustedComputer: pc,
          statusText: 'Connected to $desktopName',
        );
        await refreshDeviceStatus();
        break;
      case 'pair_rejected':
        state = state.copyWith(
          isConnected: false,
          statusText: 'Pairing rejected: ${msg['reason']}',
        );
        await _socket?.close();
        break;
      case 'ping':
        _sendJson({'type': 'pong', 'ts': msg['ts']});
        break;
      case 'request_status':
        await refreshDeviceStatus();
        break;
      case 'request_apps':
        final apps = await native.getInstalledApps();
        _sendJson({'type': 'apps_list', 'apps': apps});
        break;
      case 'launch_app':
        await native.launchApp((msg['packageName'] as String?) ?? '');
        break;
      case 'mirror_control':
        final action = (msg['action'] as String?) ?? '';
        final quality = (msg['quality'] as String?) ?? 'medium';
        if (action == 'start') {
          final ok = await native.requestScreenCapture();
          state = state.copyWith(isSharingScreen: ok);
        } else {
          await native.setMirrorControl(action, quality);
          if (action == 'stop') {
            state = state.copyWith(isSharingScreen: false);
          }
        }
        break;
      case 'input_tap':
        await native.performTap(
          (msg['x'] as num).toDouble(),
          (msg['y'] as num).toDouble(),
        );
        break;
      case 'input_swipe':
        await native.performSwipe(
          (msg['x1'] as num).toDouble(),
          (msg['y1'] as num).toDouble(),
          (msg['x2'] as num).toDouble(),
          (msg['y2'] as num).toDouble(),
          (msg['durationMs'] as num?)?.toInt() ?? 250,
        );
        break;
      case 'input_key':
        await native.performSystemKey((msg['action'] as String?) ?? '');
        break;
      case 'input_text':
        await native.performTextInput((msg['text'] as String?) ?? '');
        break;
      case 'dismiss_notification':
        await native.dismissNotification((msg['id'] as String?) ?? '');
        break;
      case 'saf_list_request':
        final files = await native.listSafFiles();
        _sendJson({'type': 'saf_list_response', 'path': '', 'entries': files});
        break;
      case 'file_download_request':
        final uri = (msg['uri'] as String?) ?? '';
        final fileName = (msg['fileName'] as String?) ?? 'file';
        final b64 = await native.readSafFileBase64(uri);
        if (b64 != null) {
          _sendJson({
            'type': 'file_transfer_data',
            'fileName': fileName,
            'base64Data': b64,
          });
        }
        break;
      case 'file_transfer_data':
        await native.writeSafFileBase64(
          (msg['fileName'] as String?) ?? 'file.bin',
          (msg['base64Data'] as String?) ?? '',
        );
        break;
      case 'clipboard_sync':
        if (state.clipboardSyncEnabled) {
          await Clipboard.setData(
            ClipboardData(text: (msg['text'] as String?) ?? ''),
          );
        }
        break;
      case 'open_android_settings':
        final target = (msg['target'] as String?) ?? '';
        if (target == 'accessibility') {
          await native.openAccessibilitySettings();
        } else if (target == 'notifications') {
          await native.openNotificationSettings();
        } else if (target == 'storage') {
          await native.openSafFolderPicker();
        }
        break;
      case 'disconnect':
        await disconnect();
        break;
    }
  }

  void toggleClipboardSync(bool enabled) {
    state = state.copyWith(clipboardSyncEnabled: enabled);
  }

  void toggleNotificationSync(bool enabled) {
    state = state.copyWith(notificationSyncEnabled: enabled);
  }

  Future<void> disconnect() async {
    await native.stopScreenCapture();
    await _socket?.close();
    _socket = null;
    state = state.copyWith(
      isConnected: false,
      isSharingScreen: false,
      statusText: 'Disconnected',
    );
  }

  Future<void> revokeTrustedComputer() async {
    await disconnect();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_trustedKey);
    state = state.copyWith(
      clearTrusted: true,
      statusText: 'Trusted computer removed',
    );
  }

  void _sendJson(Map<String, dynamic> data) {
    if (_socket != null && _socket!.readyState == WebSocket.open) {
      _socket!.add(jsonEncode(data));
    }
  }
}
