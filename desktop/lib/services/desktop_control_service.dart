import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import '../core/protocol.dart';

class DesktopControlService {
  HttpServer? _server;
  WebSocket? _activeSocket;
  String? _activeDeviceId;
  Timer? _pingTimer;
  DateTime? _lastPingSent;

  final List<DateTime> _recentPairingAttempts = [];

  bool get isListening => _server != null;
  bool get hasActiveSocket => _activeSocket != null;
  String? get activeDeviceId => _activeDeviceId;

  static String generateSecureHex(int byteLength) {
    final rng = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static String sha256Hex(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  Future<String> resolveLocalLanIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        final lower = iface.name.toLowerCase();
        if (lower.contains('vethernet') ||
            lower.contains('wsl') ||
            lower.contains('docker') ||
            lower.contains('virtual')) {
          continue;
        }
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && !addr.address.startsWith('169.254.')) {
            return addr.address;
          }
        }
      }
      for (final iface in interfaces) {
        if (iface.addresses.isNotEmpty) {
          return iface.addresses.first.address;
        }
      }
    } catch (_) {}
    return '127.0.0.1';
  }

  bool isRateLimited() {
    final now = DateTime.now();
    _recentPairingAttempts.removeWhere(
      (t) => now.difference(t).inSeconds > 60,
    );
    if (_recentPairingAttempts.length >=
        PrivateDroidProtocol.maxPairingAttemptsPerMinute) {
      return true;
    }
    _recentPairingAttempts.add(now);
    return false;
  }

  Future<void> startServer({
    required int port,
    required void Function(Map<String, dynamic> message, WebSocket socket)
        onJsonMessage,
    required void Function(Uint8List frameBytes) onBinaryFrame,
    required void Function(String reason) onDisconnected,
  }) async {
    await stopServer();
    _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _server!.listen((HttpRequest request) async {
      if (request.uri.path == '/ws' &&
          WebSocketTransformer.isUpgradeRequest(request)) {
        final socket = await WebSocketTransformer.upgrade(request);
        _attachSocket(
          socket: socket,
          onJsonMessage: onJsonMessage,
          onBinaryFrame: onBinaryFrame,
          onDisconnected: onDisconnected,
        );
      } else {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.text
          ..write('PrivateDroid AI Desktop Endpoint')
          ..close();
      }
    });
  }

  void _attachSocket({
    required WebSocket socket,
    required void Function(Map<String, dynamic> message, WebSocket socket)
        onJsonMessage,
    required void Function(Uint8List frameBytes) onBinaryFrame,
    required void Function(String reason) onDisconnected,
  }) {
    _activeSocket?.close();
    _activeSocket = socket;
    _startPingLoop();

    socket.listen(
      (dynamic data) {
        if (data is String) {
          try {
            final decoded = jsonDecode(data);
            if (decoded is Map<String, dynamic>) {
              onJsonMessage(decoded, socket);
            }
          } catch (_) {}
        } else if (data is List<int>) {
          onBinaryFrame(Uint8List.fromList(data));
        }
      },
      onDone: () {
        if (_activeSocket == socket) {
          _activeSocket = null;
          _activeDeviceId = null;
          _pingTimer?.cancel();
          onDisconnected('Connection closed by remote device');
        }
      },
      onError: (_) {
        if (_activeSocket == socket) {
          _activeSocket = null;
          _activeDeviceId = null;
          _pingTimer?.cancel();
          onDisconnected('Network connection interrupted');
        }
      },
      cancelOnError: true,
    );
  }

  void markAuthenticatedDevice(String deviceId) {
    _activeDeviceId = deviceId;
  }

  void _startPingLoop() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (_activeSocket != null) {
        _lastPingSent = DateTime.now();
        sendJson({
          'type': PrivateDroidProtocol.typePing,
          'ts': _lastPingSent!.millisecondsSinceEpoch,
        });
      }
    });
  }

  int? computePongLatency() {
    if (_lastPingSent == null) return null;
    return DateTime.now().difference(_lastPingSent!).inMilliseconds;
  }

  void sendJson(Map<String, dynamic> payload, {WebSocket? targetSocket}) {
    final socket = targetSocket ?? _activeSocket;
    if (socket == null || socket.readyState != WebSocket.open) return;
    socket.add(jsonEncode(payload));
  }

  Future<void> disconnectActive({String reason = 'Disconnected by desktop'}) async {
    final socket = _activeSocket;
    if (socket != null) {
      sendJson({
        'type': PrivateDroidProtocol.typeDisconnect,
        'reason': reason,
      }, targetSocket: socket);
      await socket.close();
      _activeSocket = null;
      _activeDeviceId = null;
      _pingTimer?.cancel();
    }
  }

  Future<void> stopServer() async {
    await disconnectActive(reason: 'Server stopped');
    await _server?.close(force: true);
    _server = null;
  }
}
