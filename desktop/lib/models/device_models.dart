import 'dart:typed_data';

enum ConnectionStateStatus {
  offline,
  listening,
  pairingPending,
  connected,
  locked,
}

class TrustedDevice {
  const TrustedDevice({
    required this.deviceId,
    required this.deviceName,
    required this.manufacturer,
    required this.model,
    required this.androidVersion,
    required this.trustTokenHash,
    required this.lastConnectedAt,
    this.revoked = false,
  });

  final String deviceId;
  final String deviceName;
  final String manufacturer;
  final String model;
  final String androidVersion;
  final String trustTokenHash;
  final DateTime lastConnectedAt;
  final bool revoked;

  TrustedDevice copyWith({
    String? deviceName,
    DateTime? lastConnectedAt,
    bool? revoked,
  }) {
    return TrustedDevice(
      deviceId: deviceId,
      deviceName: deviceName ?? this.deviceName,
      manufacturer: manufacturer,
      model: model,
      androidVersion: androidVersion,
      trustTokenHash: trustTokenHash,
      lastConnectedAt: lastConnectedAt ?? this.lastConnectedAt,
      revoked: revoked ?? this.revoked,
    );
  }

  Map<String, dynamic> toJson() => {
        'deviceId': deviceId,
        'deviceName': deviceName,
        'manufacturer': manufacturer,
        'model': model,
        'androidVersion': androidVersion,
        'trustTokenHash': trustTokenHash,
        'lastConnectedAt': lastConnectedAt.toIso8601String(),
        'revoked': revoked,
      };

  factory TrustedDevice.fromJson(Map<String, dynamic> json) => TrustedDevice(
        deviceId: json['deviceId'] as String,
        deviceName: json['deviceName'] as String,
        manufacturer: (json['manufacturer'] as String?) ?? 'Android',
        model: (json['model'] as String?) ?? 'Device',
        androidVersion: (json['androidVersion'] as String?) ?? '-',
        trustTokenHash: json['trustTokenHash'] as String,
        lastConnectedAt: DateTime.parse(json['lastConnectedAt'] as String),
        revoked: (json['revoked'] as bool?) ?? false,
      );
}

class PairingSessionInfo {
  const PairingSessionInfo({
    required this.token,
    required this.challenge,
    required this.hostIp,
    required this.port,
    required this.desktopName,
    required this.expiresAt,
    this.used = false,
  });

  final String token;
  final String challenge;
  final String hostIp;
  final int port;
  final String desktopName;
  final DateTime expiresAt;
  final bool used;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  int get secondsRemaining {
    final diff = expiresAt.difference(DateTime.now()).inSeconds;
    return diff < 0 ? 0 : diff;
  }

  String get qrPayload =>
      '{"v":1,"host":"$hostIp","port":$port,"token":"$token","challenge":"$challenge","desktop":"$desktopName","exp":${expiresAt.millisecondsSinceEpoch}}';
}

class AndroidPermissionState {
  const AndroidPermissionState({
    this.screenSharing = false,
    this.accessibility = false,
    this.notifications = false,
    this.storage = false,
  });

  final bool screenSharing;
  final bool accessibility;
  final bool notifications;
  final bool storage;

  factory AndroidPermissionState.fromJson(Map<String, dynamic> json) {
    return AndroidPermissionState(
      screenSharing: (json['screen'] as bool?) ?? false,
      accessibility: (json['accessibility'] as bool?) ?? false,
      notifications: (json['notifications'] as bool?) ?? false,
      storage: (json['storage'] as bool?) ?? false,
    );
  }
}

class AndroidDeviceStatus {
  const AndroidDeviceStatus({
    this.deviceName = 'No Phone Connected',
    this.manufacturer = '-',
    this.model = '-',
    this.androidVersion = '-',
    this.batteryPercent = 0,
    this.isCharging = false,
    this.wifiSsid = '-',
    this.ipAddress = '-',
    this.orientation = 'portrait',
    this.screenWidth = 1080,
    this.screenHeight = 2400,
    this.lastSyncedAt,
    this.permissions = const AndroidPermissionState(),
  });

  final String deviceName;
  final String manufacturer;
  final String model;
  final String androidVersion;
  final int batteryPercent;
  final bool isCharging;
  final String wifiSsid;
  final String ipAddress;
  final String orientation;
  final int screenWidth;
  final int screenHeight;
  final DateTime? lastSyncedAt;
  final AndroidPermissionState permissions;

  factory AndroidDeviceStatus.fromJson(Map<String, dynamic> json) {
    return AndroidDeviceStatus(
      deviceName: (json['deviceName'] as String?) ?? 'Android Phone',
      manufacturer: (json['manufacturer'] as String?) ?? 'Android',
      model: (json['model'] as String?) ?? 'Phone',
      androidVersion: (json['androidVersion'] as String?) ?? '-',
      batteryPercent: (json['battery'] as num?)?.toInt() ?? 0,
      isCharging: (json['isCharging'] as bool?) ?? false,
      wifiSsid: (json['wifiName'] as String?) ?? 'Local Wi-Fi',
      ipAddress: (json['ipAddress'] as String?) ?? '-',
      orientation: (json['orientation'] as String?) ?? 'portrait',
      screenWidth: (json['screenWidth'] as num?)?.toInt() ?? 1080,
      screenHeight: (json['screenHeight'] as num?)?.toInt() ?? 2400,
      lastSyncedAt: DateTime.now(),
      permissions: json['permissions'] is Map<String, dynamic>
          ? AndroidPermissionState.fromJson(
              json['permissions'] as Map<String, dynamic>,
            )
          : const AndroidPermissionState(),
    );
  }
}

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageName,
    required this.appName,
    this.lastLaunchedAt,
  });

  final String packageName;
  final String appName;
  final DateTime? lastLaunchedAt;

  factory InstalledAppInfo.fromJson(Map<String, dynamic> json) {
    return InstalledAppInfo(
      packageName: json['packageName'] as String,
      appName: (json['appName'] as String?) ?? json['packageName'] as String,
    );
  }
}

class AndroidNotificationItem {
  const AndroidNotificationItem({
    required this.id,
    required this.packageName,
    required this.appName,
    required this.title,
    required this.preview,
    required this.timestamp,
  });

  final String id;
  final String packageName;
  final String appName;
  final String title;
  final String preview;
  final DateTime timestamp;

  factory AndroidNotificationItem.fromJson(Map<String, dynamic> json) {
    return AndroidNotificationItem(
      id: (json['id'] as String?) ?? DateTime.now().millisecondsSinceEpoch.toString(),
      packageName: (json['packageName'] as String?) ?? '',
      appName: (json['appName'] as String?) ?? 'App',
      title: (json['title'] as String?) ?? '',
      preview: (json['preview'] as String?) ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (json['timestamp'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}

class RemoteFileEntry {
  const RemoteFileEntry({
    required this.name,
    required this.uri,
    required this.isDirectory,
    required this.sizeBytes,
  });

  final String name;
  final String uri;
  final bool isDirectory;
  final int sizeBytes;

  factory RemoteFileEntry.fromJson(Map<String, dynamic> json) {
    return RemoteFileEntry(
      name: (json['name'] as String?) ?? 'File',
      uri: (json['uri'] as String?) ?? '',
      isDirectory: (json['isDirectory'] as bool?) ?? false,
      sizeBytes: (json['size'] as num?)?.toInt() ?? 0,
    );
  }
}

class FileTransferTask {
  const FileTransferTask({
    required this.id,
    required this.fileName,
    required this.direction,
    required this.sizeBytes,
    required this.progress,
    required this.status,
  });

  final String id;
  final String fileName;
  final String direction; // 'upload' or 'download'
  final int sizeBytes;
  final double progress;
  final String status; // 'transferring', 'completed', 'cancelled', 'failed'

  FileTransferTask copyWith({double? progress, String? status}) {
    return FileTransferTask(
      id: id,
      fileName: fileName,
      direction: direction,
      sizeBytes: sizeBytes,
      progress: progress ?? this.progress,
      status: status ?? this.status,
    );
  }
}

class ConnectionLogEntry {
  const ConnectionLogEntry({
    required this.timestamp,
    required this.deviceName,
    required this.event,
    required this.details,
  });

  final DateTime timestamp;
  final String deviceName;
  final String event;
  final String details;

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'deviceName': deviceName,
        'event': event,
        'details': details,
      };

  factory ConnectionLogEntry.fromJson(Map<String, dynamic> json) =>
      ConnectionLogEntry(
        timestamp: DateTime.parse(json['timestamp'] as String),
        deviceName: json['deviceName'] as String,
        event: json['event'] as String,
        details: json['details'] as String,
      );
}

class PrivacyPreferences {
  const PrivacyPreferences({
    this.clipboardSyncEnabled = false,
    this.notificationSyncEnabled = false,
    this.hideNotificationPreviews = true,
    this.cloudBackupEnabled = false,
    this.autoReconnectTrusted = true,
    this.privacyLocked = false,
  });

  final bool clipboardSyncEnabled;
  final bool notificationSyncEnabled;
  final bool hideNotificationPreviews;
  final bool cloudBackupEnabled;
  final bool autoReconnectTrusted;
  final bool privacyLocked;

  PrivacyPreferences copyWith({
    bool? clipboardSyncEnabled,
    bool? notificationSyncEnabled,
    bool? hideNotificationPreviews,
    bool? cloudBackupEnabled,
    bool? autoReconnectTrusted,
    bool? privacyLocked,
  }) {
    return PrivacyPreferences(
      clipboardSyncEnabled: clipboardSyncEnabled ?? this.clipboardSyncEnabled,
      notificationSyncEnabled:
          notificationSyncEnabled ?? this.notificationSyncEnabled,
      hideNotificationPreviews:
          hideNotificationPreviews ?? this.hideNotificationPreviews,
      cloudBackupEnabled: cloudBackupEnabled ?? this.cloudBackupEnabled,
      autoReconnectTrusted: autoReconnectTrusted ?? this.autoReconnectTrusted,
      privacyLocked: privacyLocked ?? this.privacyLocked,
    );
  }

  Map<String, dynamic> toJson() => {
        'clipboardSyncEnabled': clipboardSyncEnabled,
        'notificationSyncEnabled': notificationSyncEnabled,
        'hideNotificationPreviews': hideNotificationPreviews,
        'cloudBackupEnabled': cloudBackupEnabled,
        'autoReconnectTrusted': autoReconnectTrusted,
        'privacyLocked': privacyLocked,
      };

  factory PrivacyPreferences.fromJson(Map<String, dynamic> json) =>
      PrivacyPreferences(
        clipboardSyncEnabled:
            (json['clipboardSyncEnabled'] as bool?) ?? false,
        notificationSyncEnabled:
            (json['notificationSyncEnabled'] as bool?) ?? false,
        hideNotificationPreviews:
            (json['hideNotificationPreviews'] as bool?) ?? true,
        cloudBackupEnabled: (json['cloudBackupEnabled'] as bool?) ?? false,
        autoReconnectTrusted:
            (json['autoReconnectTrusted'] as bool?) ?? true,
        privacyLocked: (json['privacyLocked'] as bool?) ?? false,
      );
}

class MirrorState {
  const MirrorState({
    this.isStreaming = false,
    this.isPaused = false,
    this.quality = 'medium',
    this.fps = 0,
    this.latencyMs = 0,
    this.latestFrame,
  });

  final bool isStreaming;
  final bool isPaused;
  final String quality;
  final int fps;
  final int latencyMs;
  final Uint8List? latestFrame;

  MirrorState copyWith({
    bool? isStreaming,
    bool? isPaused,
    String? quality,
    int? fps,
    int? latencyMs,
    Uint8List? latestFrame,
    bool clearFrame = false,
  }) {
    return MirrorState(
      isStreaming: isStreaming ?? this.isStreaming,
      isPaused: isPaused ?? this.isPaused,
      quality: quality ?? this.quality,
      fps: fps ?? this.fps,
      latencyMs: latencyMs ?? this.latencyMs,
      latestFrame: clearFrame ? null : (latestFrame ?? this.latestFrame),
    );
  }
}
