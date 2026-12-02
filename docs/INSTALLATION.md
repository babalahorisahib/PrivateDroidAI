# PrivateDroid AI — Installation & Quick Start

## Prerequisites
- **Windows 10/11** with Flutter SDK (`3.24+` / `3.47+`) and Visual Studio C++ Desktop workload.
- **Android 10+ (API 29+)** phone on the same Wi-Fi network as the Windows PC.

## 1. Run Windows Desktop App
```bash
cd PrivateDroidAI/desktop
flutter pub get
flutter run -d windows
```
To build the Windows Release executable:
```bash
flutter build windows --release
```

## 2. Build / Run Android Companion App
```bash
cd PrivateDroidAI/android_companion
flutter pub get
flutter run -d android
```
Or build an APK (locally or via GitHub Actions):
```bash
flutter build apk --release
```

## 3. First-Time Pairing
1. Open **PrivateDroid AI** on Windows and go to **Connect Android**.
2. Open **PrivateDroid Companion** on Android and tap **Scan QR Code**.
3. Scan the QR code shown on Windows and tap **Confirm & Trust**.
4. Grant individual permissions in **Permission Center** only for the features you want to use.
