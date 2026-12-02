# PrivateDroid AI — Android Permissions & OS Limitations

PrivateDroid AI never requests all permissions at startup. Each permission is requested only when the user enables its corresponding feature:

| Feature | Android Permission / Mechanism | OS Limitations |
|---|---|---|
| QR Scanning | `CAMERA` | Requested only when opening the QR scanner. |
| Screen Mirroring | `MediaProjection` + `FOREGROUND_SERVICE_MEDIA_PROJECTION` | Requires explicit OS consent dialog per session; `FLAG_SECURE` & DRM apps appear black. |
| Remote Touch & Nav | `AccessibilityService` (`PrivateDroidAccessibilityService`) | Must be manually enabled in Android Settings -> Accessibility; cannot bypass lockscreen/secure dialogs. |
| Notification Sync | `NotificationListenerService` | Must be manually enabled in Notification Access settings; OTP/banking/password notifications are filtered locally. |
| File Manager | Storage Access Framework (`ACTION_OPEN_DOCUMENT_TREE`) | Accesses only the specific folder(s) chosen by the user; private app data (`/data/data`) is inaccessible. |
| Clipboard Sync | `ClipboardManager` | Android 10+ restricts background clipboard reads when the companion app is not in focus. |
| App Launcher | `QUERY_ALL_PACKAGES` / `PackageManager` | Launches exported launcher activities only; cannot read private app data. |
