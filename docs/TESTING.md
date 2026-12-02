# PrivateDroid AI — Testing & Troubleshooting

## Automated Tests
- Desktop unit & widget tests:
  ```bash
  cd PrivateDroidAI/desktop
  flutter analyze
  flutter test
  ```
- Android companion unit & widget tests:
  ```bash
  cd PrivateDroidAI/android_companion
  flutter analyze
  flutter test
  ```

## Hardware Verification Checklist (Real Windows PC + Real Android Phone)
- [ ] First-time QR pairing & mutual confirmation
- [ ] Expired QR token rejection & single-use replay rejection
- [ ] Trusted-device reconnection without re-scanning QR
- [ ] Device rename & device revocation
- [ ] Live MediaProjection screen mirroring (portrait + landscape rotation)
- [ ] Remote mouse click, scroll, and keyboard input via AccessibilityService
- [ ] App listing & launching
- [ ] Notification sync (OFF by default, OTP/banking filtered)
- [ ] SAF authorized file upload/download
- [ ] Clipboard sync (OFF by default, manual sync)
- [ ] Emergency Disconnect & Stop Screen Sharing

## Common Troubleshooting
- **Phone cannot reach PC over Wi-Fi:** Ensure both devices are on the same Wi-Fi subnet and Windows Firewall allows inbound TCP on the selected PrivateDroid port (default `8765`).
- **Touch/clicks do not work:** Enable **PrivateDroid Accessibility** in Android `Settings -> Accessibility`.
- **Screen appears black on a specific app:** That app sets `FLAG_SECURE` (e.g. banking/DRM apps). Android blocks capture by design.
