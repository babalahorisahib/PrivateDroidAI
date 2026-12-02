/// Shared wire protocol constants between PrivateDroid Desktop and Android Companion.
class PrivateDroidProtocol {
  static const int defaultPort = 8765;
  static const int defaultPairingTtlSeconds = 180;
  static const int maxPairingAttemptsPerMinute = 5;

  // Pairing & Session
  static const String typePairRequest = 'pair_request';
  static const String typePairConfirmed = 'pair_confirmed';
  static const String typePairRejected = 'pair_rejected';
  static const String typeTrustedReconnect = 'trusted_reconnect';
  static const String typeDisconnect = 'disconnect';
  static const String typePing = 'ping';
  static const String typePong = 'pong';

  // Status & Permissions
  static const String typeDeviceStatus = 'device_status';
  static const String typeRequestStatus = 'request_status';
  static const String typeOpenAndroidSettings = 'open_android_settings';

  // Screen Mirroring & Input
  static const String typeMirrorControl = 'mirror_control';
  static const String typeInputTap = 'input_tap';
  static const String typeInputSwipe = 'input_swipe';
  static const String typeInputKey = 'input_key';
  static const String typeInputText = 'input_text';

  // Apps
  static const String typeRequestApps = 'request_apps';
  static const String typeAppsList = 'apps_list';
  static const String typeLaunchApp = 'launch_app';

  // Notifications
  static const String typeNotificationEvent = 'notification_event';
  static const String typeDismissNotification = 'dismiss_notification';

  // Files (SAF)
  static const String typeSafListRequest = 'saf_list_request';
  static const String typeSafListResponse = 'saf_list_response';
  static const String typeFileDownloadRequest = 'file_download_request';
  static const String typeFileTransferData = 'file_transfer_data';

  // Clipboard
  static const String typeClipboardSync = 'clipboard_sync';
}
