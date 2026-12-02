import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privatedroid_desktop/main.dart';
import 'package:privatedroid_desktop/models/device_models.dart';
import 'package:privatedroid_desktop/services/desktop_control_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Privacy defaults are strictly OFF', () {
    const prefs = PrivacyPreferences();
    expect(prefs.clipboardSyncEnabled, isFalse);
    expect(prefs.notificationSyncEnabled, isFalse);
    expect(prefs.hideNotificationPreviews, isTrue);
    expect(prefs.cloudBackupEnabled, isFalse);
  });

  test('Pairing challenge-response hash and rate limiter work', () {
    final token = DesktopControlService.generateSecureHex(32);
    final challenge = DesktopControlService.generateSecureHex(16);
    expect(token.length, 64);
    expect(challenge.length, 32);

    final response = DesktopControlService.sha256Hex('$token:$challenge');
    expect(response, DesktopControlService.sha256Hex('$token:$challenge'));

    final service = DesktopControlService();
    for (var i = 0; i < 5; i++) {
      expect(service.isRateLimited(), isFalse);
    }
    expect(service.isRateLimited(), isTrue);
  });

  testWidgets('PrivateDroidDesktopApp renders sidebar and Dashboard',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(child: PrivateDroidDesktopApp()),
    );
    await tester.pump();

    expect(find.text('PrivateDroid AI'), findsOneWidget);
    expect(find.text('Connect Android'), findsWidgets);
    expect(find.text('Privacy & Security'), findsWidgets);
  });
}
