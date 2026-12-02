# PrivateDroid AI — Architecture

## Overview
PrivateDroid AI is a privacy-first, local-network-first Android Desktop Control Center consisting of:

1. **Windows Desktop (`desktop/`)** — Flutter Windows application using Clean Architecture + Riverpod (`flutter_riverpod`).
   - Runs a local authenticated WebSocket server (`ws://<PC-LAN-IP>:<PORT>`) for direct low-latency LAN communication.
   - Generates cryptographically random, single-use, short-lived pairing tokens encoded into a QR code (`qr_flutter`).
   - Renders live Android screen frames, maps pointer/keyboard events, manages authorized file transfers, and enforces privacy defaults.
2. **Android Companion (`android_companion/`)** — Flutter + Native Kotlin Android application.
   - Scans the desktop QR code (`mobile_scanner`) or accepts a manual pairing payload, verifies challenge-response, and asks explicit user confirmation before trusting the PC.
   - Bridges Flutter UI to Android OS APIs via `MethodChannel` (`com.privatedroid.companion/native`):
     - `MediaProjectionCaptureService` (Foreground Service + `VirtualDisplay` + `ImageReader`)
     - `PrivateDroidAccessibilityService` (Opt-in gesture & navigation actions)
     - `PrivateDroidNotificationListener` (Opt-in notification sync with OTP/banking/password filtering)
     - `SafFileBridge` (Storage Access Framework authorized folder access)
     - `AppLauncherBridge` (Permitted app listing & launch)
     - `DeviceStatusBridge` (Battery, charging, Wi-Fi, orientation, device metadata)
3. **Backend (`backend/supabase/`)** — Offline-ready PostgreSQL + RLS schema (`001_privatedroid_schema.sql`) for optional cloud device registry, pairing metadata, and user preferences when connected to Supabase later. Continuous video frames and notification payloads are **never** sent through Supabase.

## Transport & Security Flow
1. Desktop generates a 256-bit random pairing token + session secret + LAN IP/port, displays QR with countdown (default 180s).
2. Android scans QR -> connects over local Wi-Fi WebSocket -> sends device identity + challenge response -> user taps **Confirm & Trust** on Android.
3. Desktop issues a persistent device trust token stored locally (never raw passwords or service-role keys).
4. Subsequent sessions reconnect directly using the trusted device identity + HMAC-verified session handshake, unless revoked or expired.
