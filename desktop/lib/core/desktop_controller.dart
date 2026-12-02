import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/protocol.dart';
import '../models/device_models.dart';
import '../repositories/local_storage_repository.dart';
import '../services/desktop_control_service.dart';

class DesktopAppState {
  const DesktopAppState({
    this.selectedNavIndex = 0,
    this.isDarkMode = true,
    this.port = PrivateDroidProtocol.defaultPort,
    this.connectionState = ConnectionStateStatus.offline,
    this.pairingSession,
    this.activeDevice,
    this.deviceStatus = const AndroidDeviceStatus(),
    this.trustedDevices = const [],
    this.apps = const [],
    this.notifications = const [],
    this.remoteFiles = const [],
    this.currentRemotePath = '',
    this.transfers = const [],
    this.logs = const [],
    this.preferences = const PrivacyPreferences(),
    this.mirror = const MirrorState(),
    this.lastClipboardText = '',
    this.statusBanner = 'Server initializing...',
  });

  final int selectedNavIndex;
  final bool isDarkMode;
  final int port;
  final ConnectionStateStatus connectionState;
  final PairingSessionInfo? pairingSession;
  final TrustedDevice? activeDevice;
  final AndroidDeviceStatus deviceStatus;
  final List<TrustedDevice> trustedDevices;
  final List<InstalledAppInfo> apps;
  final List<AndroidNotificationItem> notifications;
  final List<RemoteFileEntry> remoteFiles;
  final String currentRemotePath;
  final List<FileTransferTask> transfers;
  final List<ConnectionLogEntry> logs;
  final PrivacyPreferences preferences;
  final MirrorState mirror;
  final String lastClipboardText;
  final String statusBanner;

  bool get isConnected =>
      connectionState == ConnectionStateStatus.connected &&
      !preferences.privacyLocked;

  DesktopAppState copyWith({
    int? selectedNavIndex,
    bool? isDarkMode,
    int? port,
    ConnectionStateStatus? connectionState,
    PairingSessionInfo? pairingSession,
    TrustedDevice? activeDevice,
    bool clearActiveDevice = false,
    AndroidDeviceStatus? deviceStatus,
    List<TrustedDevice>? trustedDevices,
    List<InstalledAppInfo>? apps,
    List<AndroidNotificationItem>? notifications,
    List<RemoteFileEntry>? remoteFiles,
    String? currentRemotePath,
    List<FileTransferTask>? transfers,
    List<ConnectionLogEntry>? logs,
    PrivacyPreferences? preferences,
    MirrorState? mirror,
    String? lastClipboardText,
    String? statusBanner,
  }) {
    return DesktopAppState(
      selectedNavIndex: selectedNavIndex ?? this.selectedNavIndex,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      port: port ?? this.port,
      connectionState: connectionState ?? this.connectionState,
      pairingSession: pairingSession ?? this.pairingSession,
      activeDevice:
          clearActiveDevice ? null : (activeDevice ?? this.activeDevice),
      deviceStatus: deviceStatus ?? this.deviceStatus,
      trustedDevices: trustedDevices ?? this.trustedDevices,
      apps: apps ?? this.apps,
      notifications: notifications ?? this.notifications,
      remoteFiles: remoteFiles ?? this.remoteFiles,
      currentRemotePath: currentRemotePath ?? this.currentRemotePath,
      transfers: transfers ?? this.transfers,
      logs: logs ?? this.logs,
      preferences: preferences ?? this.preferences,
      mirror: mirror ?? this.mirror,
      lastClipboardText: lastClipboardText ?? this.lastClipboardText,
      statusBanner: statusBanner ?? this.statusBanner,
    );
  }
}

final desktopControllerProvider =
    NotifierProvider<DesktopController, DesktopAppState>(DesktopController.new);

class DesktopController extends Notifier<DesktopAppState> {
  final LocalStorageRepository _repo = LocalStorageRepository();
  final DesktopControlService _service = DesktopControlService();
  Timer? _qrCountdownTimer;
  int _framesThisSecond = 0;
  DateTime _fpsWindowStart = DateTime.now();

  @override
  DesktopAppState build() {
    ref.onDispose(() {
      _qrCountdownTimer?.cancel();
      _service.stopServer();
    });
    Future.microtask(_initialize);
    return const DesktopAppState();
  }

  Future<void> _initialize() async {
    final results = await Future.wait([
      _repo.loadDarkMode(),
      _repo.loadPort(),
      _repo.loadTrustedDevices(),
      _repo.loadLogs(),
      _repo.loadPrivacyPreferences(),
    ]);

    state = state.copyWith(
      isDarkMode: results[0] as bool,
      port: results[1] as int,
      trustedDevices: results[2] as List<TrustedDevice>,
      logs: results[3] as List<ConnectionLogEntry>,
      preferences: results[4] as PrivacyPreferences,
    );

    await startListening();
    await regeneratePairingQr();
  }

  Future<void> startListening() async {
    try {
      await _service.startServer(
        port: state.port,
        onJsonMessage: _handleJsonMessage,
        onBinaryFrame: _handleBinaryFrame,
        onDisconnected: _handleDisconnected,
      );
      state = state.copyWith(
        connectionState: state.preferences.privacyLocked
            ? ConnectionStateStatus.locked
            : ConnectionStateStatus.listening,
        statusBanner: 'Listening on local Wi-Fi port ${state.port}',
      );
    } catch (e) {
      state = state.copyWith(
        connectionState: ConnectionStateStatus.offline,
        statusBanner: 'Port ${state.port} unavailable: $e',
      );
    }
  }

  Future<void> regeneratePairingQr({int ttlSeconds = 180}) async {
    final hostIp = await _service.resolveLocalLanIp();
    final session = PairingSessionInfo(
      token: DesktopControlService.generateSecureHex(32),
      challenge: DesktopControlService.generateSecureHex(16),
      hostIp: hostIp,
      port: state.port,
      desktopName: Platform.localHostname,
      expiresAt: DateTime.now().add(Duration(seconds: ttlSeconds)),
    );
    state = state.copyWith(pairingSession: session);
    _qrCountdownTimer?.cancel();
    _qrCountdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.pairingSession != null && !state.pairingSession!.isExpired) {
        state = state.copyWith(pairingSession: state.pairingSession);
      } else {
        _qrCountdownTimer?.cancel();
      }
    });
  }

  void selectNav(int index) {
    state = state.copyWith(selectedNavIndex: index);
  }

  Future<void> toggleTheme() async {
    final next = !state.isDarkMode;
    state = state.copyWith(isDarkMode: next);
    await _repo.saveDarkMode(next);
  }

  Future<void> updatePort(int newPort) async {
    if (newPort < 1024 || newPort > 65535) return;
    state = state.copyWith(port: newPort);
    await _repo.savePort(newPort);
    await startListening();
    await regeneratePairingQr();
  }

  void _handleJsonMessage(Map<String, dynamic> msg, WebSocket socket) {
    final type = msg['type'] as String? ?? '';
    switch (type) {
      case PrivateDroidProtocol.typePairRequest:
        _handlePairRequest(msg, socket);
        break;
      case PrivateDroidProtocol.typeTrustedReconnect:
        _handleTrustedReconnect(msg, socket);
        break;
      case PrivateDroidProtocol.typePong:
        final latency = _service.computePongLatency();
        if (latency != null) {
          state = state.copyWith(
            mirror: state.mirror.copyWith(latencyMs: latency),
          );
        }
        break;
      case PrivateDroidProtocol.typeDeviceStatus:
        final status = AndroidDeviceStatus.fromJson(msg);
        state = state.copyWith(deviceStatus: status);
        break;
      case PrivateDroidProtocol.typeAppsList:
        final rawApps = (msg['apps'] as List<dynamic>? ?? [])
            .map((e) => InstalledAppInfo.fromJson(e as Map<String, dynamic>))
            .toList();
        state = state.copyWith(apps: rawApps);
        break;
      case PrivateDroidProtocol.typeNotificationEvent:
        if (!state.preferences.notificationSyncEnabled) return;
        final item = AndroidNotificationItem.fromJson(msg);
        state = state.copyWith(
          notifications: [item, ...state.notifications].take(100).toList(),
        );
        break;
      case PrivateDroidProtocol.typeSafListResponse:
        final entries = (msg['entries'] as List<dynamic>? ?? [])
            .map((e) => RemoteFileEntry.fromJson(e as Map<String, dynamic>))
            .toList();
        state = state.copyWith(
          remoteFiles: entries,
          currentRemotePath: (msg['path'] as String?) ?? '',
        );
        break;
      case PrivateDroidProtocol.typeFileTransferData:
        _handleIncomingFileData(msg);
        break;
      case PrivateDroidProtocol.typeClipboardSync:
        if (!state.preferences.clipboardSyncEnabled) return;
        final text = (msg['text'] as String?) ?? '';
        state = state.copyWith(lastClipboardText: text);
        break;
    }
  }

  Future<void> _handlePairRequest(
    Map<String, dynamic> msg,
    WebSocket socket,
  ) async {
    if (state.preferences.privacyLocked) {
      _service.sendJson({
        'type': PrivateDroidProtocol.typePairRejected,
        'reason': 'Desktop Privacy Lock is enabled',
      }, targetSocket: socket);
      return;
    }

    if (_service.isRateLimited()) {
      _service.sendJson({
        'type': PrivateDroidProtocol.typePairRejected,
        'reason': 'Too many pairing attempts. Wait 60 seconds.',
      }, targetSocket: socket);
      return;
    }

    final session = state.pairingSession;
    final token = (msg['token'] as String?) ?? '';
    final challengeResponse = (msg['challengeResponse'] as String?) ?? '';

    if (session == null || session.used || session.isExpired) {
      _service.sendJson({
        'type': PrivateDroidProtocol.typePairRejected,
        'reason': 'Pairing QR code expired or already used.',
      }, targetSocket: socket);
      return;
    }

    final expectedResponse =
        DesktopControlService.sha256Hex('${session.token}:${session.challenge}');
    if (token != session.token || challengeResponse != expectedResponse) {
      _service.sendJson({
        'type': PrivateDroidProtocol.typePairRejected,
        'reason': 'Invalid pairing token or challenge.',
      }, targetSocket: socket);
      return;
    }

    // Consume single-use pairing token immediately
    state = state.copyWith(
      pairingSession: PairingSessionInfo(
        token: session.token,
        challenge: session.challenge,
        hostIp: session.hostIp,
        port: session.port,
        desktopName: session.desktopName,
        expiresAt: session.expiresAt,
        used: true,
      ),
    );

    final deviceId = (msg['deviceId'] as String?) ??
        DesktopControlService.generateSecureHex(12);
    final deviceName = (msg['deviceName'] as String?) ?? 'Android Phone';
    final rawTrustToken = DesktopControlService.generateSecureHex(32);
    final trustHash = DesktopControlService.sha256Hex(rawTrustToken);

    final newDevice = TrustedDevice(
      deviceId: deviceId,
      deviceName: deviceName,
      manufacturer: (msg['manufacturer'] as String?) ?? 'Android',
      model: (msg['model'] as String?) ?? 'Phone',
      androidVersion: (msg['androidVersion'] as String?) ?? '-',
      trustTokenHash: trustHash,
      lastConnectedAt: DateTime.now(),
    );

    final updatedList = [
      newDevice,
      ...state.trustedDevices.where((d) => d.deviceId != deviceId),
    ];

    _service.markAuthenticatedDevice(deviceId);
    _service.sendJson({
      'type': PrivateDroidProtocol.typePairConfirmed,
      'trustedToken': rawTrustToken,
      'deviceId': deviceId,
      'desktopName': Platform.localHostname,
    }, targetSocket: socket);

    state = state.copyWith(
      connectionState: ConnectionStateStatus.connected,
      activeDevice: newDevice,
      trustedDevices: updatedList,
      statusBanner: 'Connected to $deviceName (Encrypted LAN)',
    );
    await _repo.saveTrustedDevices(updatedList);
    await _appendLog(deviceName, 'Paired & Connected', 'Single-use QR verified');
  }

  Future<void> _handleTrustedReconnect(
    Map<String, dynamic> msg,
    WebSocket socket,
  ) async {
    if (state.preferences.privacyLocked || !state.preferences.autoReconnectTrusted) {
      _service.sendJson({
        'type': PrivateDroidProtocol.typePairRejected,
        'reason': 'Trusted reconnect disabled or Privacy Lock active',
      }, targetSocket: socket);
      return;
    }

    final deviceId = (msg['deviceId'] as String?) ?? '';
    final trustedToken = (msg['trustedToken'] as String?) ?? '';
    final match = state.trustedDevices
        .where((d) => d.deviceId == deviceId && !d.revoked)
        .firstOrNull;

    if (match == null ||
        DesktopControlService.sha256Hex(trustedToken) != match.trustTokenHash) {
      _service.sendJson({
        'type': PrivateDroidProtocol.typePairRejected,
        'reason': 'Device not trusted or has been revoked',
      }, targetSocket: socket);
      return;
    }

    final updatedDevice = match.copyWith(lastConnectedAt: DateTime.now());
    final updatedList = state.trustedDevices
        .map((d) => d.deviceId == deviceId ? updatedDevice : d)
        .toList();

    _service.markAuthenticatedDevice(deviceId);
    _service.sendJson({
      'type': PrivateDroidProtocol.typePairConfirmed,
      'deviceId': deviceId,
      'desktopName': Platform.localHostname,
    }, targetSocket: socket);

    state = state.copyWith(
      connectionState: ConnectionStateStatus.connected,
      activeDevice: updatedDevice,
      trustedDevices: updatedList,
      statusBanner: 'Reconnected to ${updatedDevice.deviceName}',
    );
    await _repo.saveTrustedDevices(updatedList);
    await _appendLog(
      updatedDevice.deviceName,
      'Trusted Reconnect',
      'Reconnected without QR scan',
    );
  }

  void _handleBinaryFrame(Uint8List frameBytes) {
    _framesThisSecond += 1;
    final now = DateTime.now();
    int fps = state.mirror.fps;
    if (now.difference(_fpsWindowStart).inMilliseconds >= 1000) {
      fps = _framesThisSecond;
      _framesThisSecond = 0;
      _fpsWindowStart = now;
    }
    state = state.copyWith(
      mirror: state.mirror.copyWith(
        isStreaming: true,
        fps: fps,
        latestFrame: frameBytes,
      ),
    );
  }

  void _handleDisconnected(String reason) {
    final name = state.activeDevice?.deviceName ?? 'Phone';
    state = state.copyWith(
      connectionState: state.preferences.privacyLocked
          ? ConnectionStateStatus.locked
          : ConnectionStateStatus.listening,
      clearActiveDevice: true,
      mirror: state.mirror.copyWith(isStreaming: false, clearFrame: true),
      statusBanner: reason,
    );
    _appendLog(name, 'Disconnected', reason);
  }

  void _handleIncomingFileData(Map<String, dynamic> msg) {
    final fileName = (msg['fileName'] as String?) ?? 'received_file';
    final base64Data = (msg['base64Data'] as String?) ?? '';
    final bytes = base64Decode(base64Data);
    final task = FileTransferTask(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fileName: fileName,
      direction: 'download',
      sizeBytes: bytes.length,
      progress: 1.0,
      status: 'completed',
    );
    state = state.copyWith(transfers: [task, ...state.transfers]);
  }

  Future<void> _appendLog(
    String deviceName,
    String event,
    String details,
  ) async {
    final entry = ConnectionLogEntry(
      timestamp: DateTime.now(),
      deviceName: deviceName,
      event: event,
      details: details,
    );
    final updated = [entry, ...state.logs].take(100).toList();
    state = state.copyWith(logs: updated);
    await _repo.saveLogs(updated);
  }

  // --- Commands sent to Android ---
  void requestDeviceStatus() =>
      _service.sendJson({'type': PrivateDroidProtocol.typeRequestStatus});

  void requestAppsList() =>
      _service.sendJson({'type': PrivateDroidProtocol.typeRequestApps});

  void launchApp(String packageName) => _service.sendJson({
        'type': PrivateDroidProtocol.typeLaunchApp,
        'packageName': packageName,
      });

  void dismissNotification(String id) {
    _service.sendJson({
      'type': PrivateDroidProtocol.typeDismissNotification,
      'id': id,
    });
    state = state.copyWith(
      notifications: state.notifications.where((n) => n.id != id).toList(),
    );
  }

  void requestSafFolder([String path = '']) {
    _service.sendJson({
      'type': PrivateDroidProtocol.typeSafListRequest,
      'path': path,
    });
  }

  void downloadRemoteFile(RemoteFileEntry entry) {
    _service.sendJson({
      'type': PrivateDroidProtocol.typeFileDownloadRequest,
      'uri': entry.uri,
      'fileName': entry.name,
    });
  }

  Future<void> uploadLocalFile(File file) async {
    final bytes = await file.readAsBytes();
    final fileName = file.uri.pathSegments.last;
    final task = FileTransferTask(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fileName: fileName,
      direction: 'upload',
      sizeBytes: bytes.length,
      progress: 1.0,
      status: 'completed',
    );
    _service.sendJson({
      'type': PrivateDroidProtocol.typeFileTransferData,
      'fileName': fileName,
      'base64Data': base64Encode(bytes),
    });
    state = state.copyWith(transfers: [task, ...state.transfers]);
  }

  void sendMirrorControl(String action, {String? quality}) {
    final nextQuality = quality ?? state.mirror.quality;
    _service.sendJson({
      'type': PrivateDroidProtocol.typeMirrorControl,
      'action': action,
      'quality': nextQuality,
    });
    state = state.copyWith(
      mirror: state.mirror.copyWith(
        quality: nextQuality,
        isPaused: action == 'pause'
            ? true
            : action == 'resume'
                ? false
                : state.mirror.isPaused,
        isStreaming: action == 'stop' ? false : state.mirror.isStreaming,
        clearFrame: action == 'stop',
      ),
    );
  }

  void sendTap(double normX, double normY) {
    _service.sendJson({
      'type': PrivateDroidProtocol.typeInputTap,
      'x': normX,
      'y': normY,
    });
  }

  void sendSwipe(double x1, double y1, double x2, double y2) {
    _service.sendJson({
      'type': PrivateDroidProtocol.typeInputSwipe,
      'x1': x1,
      'y1': y1,
      'x2': x2,
      'y2': y2,
      'durationMs': 250,
    });
  }

  void sendSystemKey(String action) {
    _service.sendJson({
      'type': PrivateDroidProtocol.typeInputKey,
      'action': action,
    });
  }

  void sendTextInput(String text) {
    if (text.isEmpty) return;
    _service.sendJson({
      'type': PrivateDroidProtocol.typeInputText,
      'text': text,
    });
  }

  void sendClipboard(String text) {
    if (!state.preferences.clipboardSyncEnabled || text.isEmpty) return;
    state = state.copyWith(lastClipboardText: text);
    _service.sendJson({
      'type': PrivateDroidProtocol.typeClipboardSync,
      'text': text,
      'source': 'windows',
    });
  }

  void openAndroidSettings(String target) {
    _service.sendJson({
      'type': PrivateDroidProtocol.typeOpenAndroidSettings,
      'target': target,
    });
  }

  // --- Device Trust & Emergency Controls ---
  Future<void> renameDevice(String deviceId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final updated = state.trustedDevices
        .map((d) => d.deviceId == deviceId ? d.copyWith(deviceName: trimmed) : d)
        .toList();
    state = state.copyWith(
      trustedDevices: updated,
      activeDevice: state.activeDevice?.deviceId == deviceId
          ? state.activeDevice!.copyWith(deviceName: trimmed)
          : state.activeDevice,
    );
    await _repo.saveTrustedDevices(updated);
  }

  Future<void> revokeDevice(String deviceId) async {
    if (state.activeDevice?.deviceId == deviceId) {
      await _service.disconnectActive(reason: 'Device revoked by desktop');
    }
    final updated = state.trustedDevices
        .map((d) => d.deviceId == deviceId ? d.copyWith(revoked: true) : d)
        .toList();
    state = state.copyWith(
      trustedDevices: updated,
      clearActiveDevice: state.activeDevice?.deviceId == deviceId,
      connectionState: ConnectionStateStatus.listening,
    );
    await _repo.saveTrustedDevices(updated);
    await _appendLog(deviceId, 'Device Revoked', 'Trust permanently revoked');
  }

  Future<void> disconnectAllSessions() async {
    await _service.disconnectActive(reason: 'Emergency disconnect');
    state = state.copyWith(
      connectionState: state.preferences.privacyLocked
          ? ConnectionStateStatus.locked
          : ConnectionStateStatus.listening,
      clearActiveDevice: true,
      mirror: state.mirror.copyWith(isStreaming: false, clearFrame: true),
      statusBanner: 'All sessions disconnected',
    );
    await _appendLog('All Devices', 'Emergency Disconnect', 'Sessions closed');
  }

  Future<void> updatePreferences(PrivacyPreferences next) async {
    state = state.copyWith(preferences: next);
    await _repo.savePrivacyPreferences(next);
    if (next.privacyLocked) {
      await disconnectAllSessions();
      state = state.copyWith(connectionState: ConnectionStateStatus.locked);
    } else if (!state.isConnected) {
      state = state.copyWith(connectionState: ConnectionStateStatus.listening);
    }
  }
}
