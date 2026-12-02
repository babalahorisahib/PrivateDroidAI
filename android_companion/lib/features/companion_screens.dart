import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/companion_connection_service.dart';

class CompanionHomeScreen extends StatefulWidget {
  const CompanionHomeScreen({
    super.key,
    required this.state,
    required this.controller,
  });

  final CompanionState state;
  final CompanionController controller;

  @override
  State<CompanionHomeScreen> createState() => _CompanionHomeScreenState();
}

class _CompanionHomeScreenState extends State<CompanionHomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _OverviewTab(state: widget.state, controller: widget.controller),
      _PermissionsTab(state: widget.state, controller: widget.controller),
      _PrivacyTab(state: widget.state, controller: widget.controller),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('PrivateDroid Companion'),
        actions: [
          if (widget.state.isSharingScreen)
            TextButton.icon(
              onPressed: () => widget.controller.native.stopScreenCapture(),
              icon: const Icon(Icons.stop_circle, color: Colors.red),
              label: const Text('Stop Share', style: TextStyle(color: Colors.red)),
            ),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Connect'),
          NavigationDestination(
              icon: Icon(Icons.verified_user_rounded), label: 'Permissions'),
          NavigationDestination(icon: Icon(Icons.security_rounded), label: 'Privacy'),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.state, required this.controller});

  final CompanionState state;
  final CompanionController controller;

  @override
  Widget build(BuildContext context) {
    final pc = state.trustedComputer;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      state.isConnected
                          ? Icons.check_circle_rounded
                          : Icons.phonelink_setup_rounded,
                      color: state.isConnected ? Colors.green : Colors.blue,
                      size: 30,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.isConnected
                                ? 'Connected to ${pc?.desktopName ?? "PC"}'
                                : 'Ready to Pair',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(state.statusText),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => QrScannerScreen(controller: controller),
                          ),
                        );
                      },
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      label: const Text('Scan Desktop QR'),
                    ),
                    if (pc != null && !state.isConnected)
                      OutlinedButton.icon(
                        onPressed: controller.reconnectTrusted,
                        icon: const Icon(Icons.sync_rounded),
                        label: Text('Reconnect ${pc.desktopName}'),
                      ),
                    if (state.isConnected)
                      FilledButton.tonalIcon(
                        onPressed: controller.disconnect,
                        icon: const Icon(Icons.link_off_rounded),
                        label: const Text('Disconnect'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (pc != null)
          Card(
            child: ListTile(
              leading: const Icon(Icons.computer_rounded),
              title: Text(pc.desktopName),
              subtitle: Text('${pc.host}:${pc.port}'),
              trailing: TextButton(
                onPressed: controller.revokeTrustedComputer,
                child: const Text('Revoke'),
              ),
            ),
          ),
      ],
    );
  }
}

class _PermissionsTab extends StatelessWidget {
  const _PermissionsTab({required this.state, required this.controller});

  final CompanionState state;
  final CompanionController controller;

  @override
  Widget build(BuildContext context) {
    final perms =
        (state.deviceStatus['permissions'] as Map?) ?? <String, dynamic>{};

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Permissions are requested individually only when you enable a feature:',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        _permCard(
          title: 'Screen Sharing (MediaProjection)',
          reason: 'Required only to mirror your screen to your Windows PC.',
          granted: perms['screen'] == true || state.isSharingScreen,
          onEnable: () => controller.native.requestScreenCapture(),
        ),
        _permCard(
          title: 'Remote Control (Accessibility)',
          reason: 'Required for remote taps, scrolling, and Back/Home/Recents.',
          granted: perms['accessibility'] == true,
          onEnable: () => controller.native.openAccessibilitySettings(),
        ),
        _permCard(
          title: 'Notification Access',
          reason: 'Optional. Filters out OTPs, passwords, and banking alerts.',
          granted: perms['notifications'] == true,
          onEnable: () => controller.native.openNotificationSettings(),
        ),
        _permCard(
          title: 'Authorized Folder (Storage Access Framework)',
          reason: 'Grants access only to the single folder you select.',
          granted: perms['storage'] == true,
          onEnable: () => controller.native.openSafFolderPicker(),
        ),
      ],
    );
  }

  Widget _permCard({
    required String title,
    required String reason,
    required bool granted,
    required VoidCallback onEnable,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(
          granted ? Icons.check_circle_rounded : Icons.shield_outlined,
          color: granted ? Colors.green : Colors.orange,
        ),
        title: Text(title),
        subtitle: Text(reason),
        trailing: FilledButton.tonal(
          onPressed: onEnable,
          child: Text(granted ? 'Active' : 'Grant'),
        ),
      ),
    );
  }
}

class _PrivacyTab extends StatelessWidget {
  const _PrivacyTab({required this.state, required this.controller});

  final CompanionState state;
  final CompanionController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Notification Sync'),
                subtitle: const Text('OFF by default • OTP/banking filtered'),
                value: state.notificationSyncEnabled,
                onChanged: controller.toggleNotificationSync,
              ),
              SwitchListTile(
                title: const Text('Clipboard Sync'),
                subtitle: const Text('OFF by default • Manual/foreground only'),
                value: state.clipboardSyncEnabled,
                onChanged: controller.toggleClipboardSync,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: controller.disconnect,
          icon: const Icon(Icons.power_settings_new_rounded),
          label: const Text('Emergency Disconnect & Stop Sharing'),
        ),
      ],
    );
  }
}

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key, required this.controller});

  final CompanionController controller;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  bool _handled = false;

  Future<void> _confirmAndPair(String rawPayload) async {
    if (_handled) return;
    _handled = true;

    String desktopName = 'Windows PC';
    try {
      final parsed = jsonDecode(rawPayload) as Map<String, dynamic>;
      desktopName = (parsed['desktop'] as String?) ?? desktopName;
    } catch (_) {
      _handled = false;
      return;
    }

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Pairing'),
        content: Text(
          'Do you want to trust "$desktopName" on your local Wi-Fi network?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm & Trust'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.controller.pairWithQrPayload(rawPayload);
      if (mounted) Navigator.of(context).pop();
    } else {
      _handled = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Desktop QR')),
      body: MobileScanner(
        onDetect: (capture) {
          final code = capture.barcodes.firstOrNull?.rawValue;
          if (code != null) {
            _confirmAndPair(code);
          }
        },
      ),
    );
  }
}
