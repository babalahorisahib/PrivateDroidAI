import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privatedroid_companion/main.dart';
import 'package:privatedroid_companion/services/companion_connection_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Companion privacy defaults are OFF', () {
    const state = CompanionState();
    expect(state.clipboardSyncEnabled, isFalse);
    expect(state.notificationSyncEnabled, isFalse);
    expect(state.isConnected, isFalse);
  });

  testWidgets('PrivateDroidCompanionApp renders main tabs',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(child: PrivateDroidCompanionApp()),
    );
    await tester.pump();

    expect(find.text('PrivateDroid Companion'), findsOneWidget);
    expect(find.text('Scan Desktop QR'), findsOneWidget);
    expect(find.text('Permissions'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);
  });
}
