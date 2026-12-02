import 'package:flutter/material.dart';
import '../core/desktop_controller.dart';
import '../theme/app_theme.dart';

class DeviceSettingsView extends StatelessWidget {
  const DeviceSettingsView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  Widget build(BuildContext context) {
    final perms = state.deviceStatus.permissions;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Android Device Settings & Permissions',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              _permTile(
                'Screen Sharing (MediaProjection)',
                perms.screenSharing,
                () => controller.sendMirrorControl('start'),
                state.isConnected,
              ),
              const Divider(height: 1),
              _permTile(
                'Remote Interaction (AccessibilityService)',
                perms.accessibility,
                () => controller.openAndroidSettings('accessibility'),
                state.isConnected,
              ),
              const Divider(height: 1),
              _permTile(
                'Notification Access (NotificationListener)',
                perms.notifications,
                () => controller.openAndroidSettings('notifications'),
                state.isConnected,
              ),
              const Divider(height: 1),
              _permTile(
                'Authorized File Access (SAF)',
                perms.storage,
                () => controller.openAndroidSettings('storage'),
                state.isConnected,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _permTile(
    String title,
    bool granted,
    VoidCallback onOpen,
    bool enabled,
  ) {
    return ListTile(
      leading: Icon(
        granted ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        color: granted ? PrivateDroidTheme.emerald : Colors.grey,
      ),
      title: Text(title),
      subtitle: Text(granted ? 'Authorized on Android' : 'Not yet enabled'),
      trailing: OutlinedButton(
        onPressed: enabled ? onOpen : null,
        child: const Text('Configure on Phone'),
      ),
    );
  }
}

class PrivacySecurityView extends StatelessWidget {
  const PrivacySecurityView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  Widget build(BuildContext context) {
    final prefs = state.preferences;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Privacy & Security Center',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 14),
        Card(
          color: PrivateDroidTheme.dangerRed.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Emergency Controls',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: PrivateDroidTheme.dangerRed,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: PrivateDroidTheme.dangerRed,
                      ),
                      onPressed: controller.disconnectAllSessions,
                      icon: const Icon(Icons.power_settings_new_rounded),
                      label: const Text('Emergency Disconnect'),
                    ),
                    OutlinedButton.icon(
                      onPressed: state.mirror.isStreaming
                          ? () => controller.sendMirrorControl('stop')
                          : null,
                      icon: const Icon(Icons.stop_screen_share_rounded),
                      label: const Text('Stop Screen Sharing'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => controller.regeneratePairingQr(),
                      icon: const Icon(Icons.qr_code_rounded),
                      label: const Text('Reset Pairing Token'),
                    ),
                    FilterChip(
                      selected: prefs.privacyLocked,
                      label: const Text('Privacy Lock'),
                      onSelected: (v) => controller.updatePreferences(
                        prefs.copyWith(privacyLocked: v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Clipboard Synchronization'),
                subtitle: const Text('Default: OFF'),
                value: prefs.clipboardSyncEnabled,
                onChanged: (v) => controller.updatePreferences(
                  prefs.copyWith(clipboardSyncEnabled: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Notification Synchronization'),
                subtitle: const Text('Default: OFF • Never uploaded to cloud'),
                value: prefs.notificationSyncEnabled,
                onChanged: (v) => controller.updatePreferences(
                  prefs.copyWith(notificationSyncEnabled: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Hide Sensitive Notification Previews'),
                subtitle: const Text('Default: ON'),
                value: prefs.hideNotificationPreviews,
                onChanged: (v) => controller.updatePreferences(
                  prefs.copyWith(hideNotificationPreviews: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Auto-Reconnect Trusted Devices'),
                subtitle: const Text('Uses SHA-256 hashed trust token'),
                value: prefs.autoReconnectTrusted,
                onChanged: (v) => controller.updatePreferences(
                  prefs.copyWith(autoReconnectTrusted: v),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Trusted Devices',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 10),
                if (state.trustedDevices.isEmpty)
                  const Text('No trusted devices registered yet.')
                else
                  ...state.trustedDevices.map(
                    (d) => ListTile(
                      leading: Icon(
                        d.revoked
                            ? Icons.block_rounded
                            : Icons.verified_user_rounded,
                        color: d.revoked
                            ? PrivateDroidTheme.dangerRed
                            : PrivateDroidTheme.emerald,
                      ),
                      title: Text(d.deviceName),
                      subtitle: Text(
                        '${d.manufacturer} ${d.model} • Last seen: ${d.lastConnectedAt.toLocal()}',
                      ),
                      trailing: d.revoked
                          ? const Chip(label: Text('Revoked'))
                          : TextButton(
                              onPressed: () => controller.revokeDevice(d.deviceId),
                              child: const Text('Revoke'),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class ConnectionHistoryView extends StatelessWidget {
  const ConnectionHistoryView({super.key, required this.state});

  final DesktopAppState state;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Connection History',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: state.logs.isEmpty
                ? const Center(child: Text('No connection history yet.'))
                : ListView.separated(
                    itemCount: state.logs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final log = state.logs[index];
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.history_rounded),
                          title: Text('${log.deviceName} — ${log.event}'),
                          subtitle: Text(log.details),
                          trailing: Text(log.timestamp.toLocal().toString()),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class DesktopSettingsView extends StatefulWidget {
  const DesktopSettingsView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  State<DesktopSettingsView> createState() => _DesktopSettingsViewState();
}

class _DesktopSettingsViewState extends State<DesktopSettingsView> {
  late TextEditingController _portCtrl;

  @override
  void initState() {
    super.initState();
    _portCtrl = TextEditingController(text: widget.state.port.toString());
  }

  @override
  void dispose() {
    _portCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Desktop Settings',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Switch between Dark and Light desktop theme'),
                value: widget.state.isDarkMode,
                onChanged: (_) => widget.controller.toggleTheme(),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _portCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Local Wi-Fi WebSocket Port',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: () {
                        final parsed = int.tryParse(_portCtrl.text);
                        if (parsed != null) {
                          widget.controller.updatePort(parsed);
                        }
                      },
                      child: const Text('Apply Port'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AboutView extends StatelessWidget {
  const AboutView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'About PrivateDroid AI',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'PrivateDroid AI — Secure Android Desktop Control Center\n\n'
              '• Local-Wi-Fi-first architecture with single-use cryptographic QR pairing.\n'
              '• Respects Android OS security boundaries: MediaProjection consent, FLAG_SECURE/DRM protection, opt-in Accessibility, opt-in Notification Listener, and Storage Access Framework.\n'
              '• Zero hidden surveillance, zero automatic cloud uploads, and zero mobile banking workflows.',
            ),
          ),
        ),
      ],
    );
  }
}
