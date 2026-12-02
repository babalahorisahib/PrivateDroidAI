# PrivateDroid AI — Security & Privacy Model

## Privacy Defaults (Strict Opt-In)
- **Clipboard Sync:** `OFF` by default.
- **Notification Sync:** `OFF` by default; sensitive previews hidden by default.
- **Cloud File Backup:** `OFF` by default.
- **Cloud Screen Recording:** `OFF` by default (zero automatic cloud uploads).
- **Microphone / Camera / Contacts / SMS / Call Logs:** Not accessed or required.
- **Mobile Banking Workflows:** Explicitly excluded; banking/OTP notifications are filtered out.

## Security Controls
1. **Cryptographic Single-Use QR Pairing:** 32-byte `Random.secure()` token, short TTL (default 3 minutes), single-use consumption, replay prevention, and pairing attempt rate limiting.
2. **Mutual Confirmation:** Android user must explicitly confirm trusting the desktop before any session becomes active.
3. **Device Trust & Revocation:** Paired devices can be renamed, disconnected, or permanently revoked from either Desktop or Android.
4. **Emergency Controls:** One-click **Emergency Disconnect**, **Stop Screen Sharing**, **Revoke All Devices**, and **Privacy Lock** on Desktop, plus persistent foreground notification **Stop Sharing** action on Android.
5. **Android OS Protections Respected:** `FLAG_SECURE` windows, DRM streams, and protected screens automatically render black/blank via `MediaProjection` — never bypassed.
6. **Zero Hardcoded Secrets:** No Supabase `service_role` keys in any client code.
