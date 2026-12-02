import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/desktop_controller.dart';
import 'features/apps_notifications_view.dart';
import 'features/dashboard_view.dart';
import 'features/files_clipboard_view.dart';
import 'features/screen_mirror_view.dart';
import 'features/security_settings_view.dart';
import 'theme/app_theme.dart';
import 'widgets/status_badge.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: PrivateDroidDesktopApp()));
}

class PrivateDroidDesktopApp extends ConsumerWidget {
  const PrivateDroidDesktopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(desktopControllerProvider);
    return MaterialApp(
      title: 'PrivateDroid AI — Desktop Control Center',
      debugShowCheckedModeBanner: false,
      themeMode: state.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: PrivateDroidTheme.light(),
      darkTheme: PrivateDroidTheme.dark(),
      home: const DesktopShell(),
    );
  }
}

class DesktopShell extends ConsumerWidget {
  const DesktopShell({super.key});

  static const List<(String, IconData)> _navItems = [
    ('Dashboard', Icons.dashboard_rounded),
    ('Connect Android', Icons.qr_code_2_rounded),
    ('My Android', Icons.phone_android_rounded),
    ('Screen Mirroring', Icons.cast_rounded),
    ('Applications', Icons.apps_rounded),
    ('Notifications', Icons.notifications_rounded),
    ('File Manager', Icons.folder_rounded),
    ('Clipboard', Icons.content_paste_rounded),
    ('Device Settings', Icons.tune_rounded),
    ('Privacy & Security', Icons.security_rounded),
    ('Connection History', Icons.history_rounded),
    ('Settings', Icons.settings_rounded),
    ('About', Icons.info_outline_rounded),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(desktopControllerProvider);
    final controller = ref.read(desktopControllerProvider.notifier);

    final body = switch (state.selectedNavIndex) {
      0 => DashboardView(state: state, controller: controller),
      1 => ConnectAndroidView(state: state, controller: controller),
      2 => MyAndroidView(state: state, controller: controller),
      3 => ScreenMirrorView(state: state, controller: controller),
      4 => ApplicationsView(state: state, controller: controller),
      5 => NotificationsView(state: state, controller: controller),
      6 => FileManagerView(state: state, controller: controller),
      7 => ClipboardView(state: state, controller: controller),
      8 => DeviceSettingsView(state: state, controller: controller),
      9 => PrivacySecurityView(state: state, controller: controller),
      10 => ConnectionHistoryView(state: state),
      11 => DesktopSettingsView(state: state, controller: controller),
      _ => const AboutView(),
    };

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 240,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
                ),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shield_moon_rounded,
                        color: PrivateDroidTheme.primaryBlue,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'PrivateDroid AI',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Toggle Theme',
                        icon: Icon(
                          state.isDarkMode
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          size: 20,
                        ),
                        onPressed: controller.toggleTheme,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: ConnectionStatusBadge(status: state.connectionState),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: _navItems.length,
                    itemBuilder: (context, index) {
                      final (label, icon) = _navItems[index];
                      final selected = state.selectedNavIndex == index;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: ListTile(
                          dense: true,
                          selected: selected,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          leading: Icon(icon, size: 20),
                          title: Text(label),
                          onTap: () => controller.selectNav(index),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}
