import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/desktop_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  Widget build(BuildContext context) {
    final device = state.activeDevice;
    final status = state.deviceStatus;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PrivateDroid AI Control Center',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.statusBanner,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            ConnectionStatusBadge(status: state.connectionState),
          ],
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossCount = constraints.maxWidth > 900 ? 4 : 2;
            return GridView(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossCount,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                mainAxisExtent: 176,
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                MetricCard(
                  title: 'Connected Phone',
                  value: device?.deviceName ?? 'Not Connected',
                  subtitle: device != null
                      ? '${device.manufacturer} ${device.model}'
                      : 'Scan QR in Connect Android',
                  icon: Icons.phone_android_rounded,
                  color: PrivateDroidTheme.primaryBlue,
                ),
                MetricCard(
                  title: 'Battery',
                  value: state.isConnected ? '${status.batteryPercent}%' : '--',
                  subtitle: state.isConnected
                      ? (status.isCharging ? 'Charging' : 'On Battery')
                      : 'Waiting for phone',
                  icon: Icons.battery_charging_full_rounded,
                  color: PrivateDroidTheme.emerald,
                ),
                MetricCard(
                  title: 'Connection Quality',
                  value: state.isConnected
                      ? '${state.mirror.latencyMs} ms'
                      : 'Standby',
                  subtitle: state.isConnected
                      ? '${state.mirror.fps} FPS • ${status.wifiSsid}'
                      : 'Local Wi-Fi Port ${state.port}',
                  icon: Icons.speed_rounded,
                  color: PrivateDroidTheme.accentTeal,
                ),
                MetricCard(
                  title: 'Privacy Defaults',
                  value: state.preferences.privacyLocked
                      ? 'LOCKED'
                      : 'Protected',
                  subtitle:
                      'Clipboard: ${state.preferences.clipboardSyncEnabled ? "ON" : "OFF"} • Notifs: ${state.preferences.notificationSyncEnabled ? "ON" : "OFF"}',
                  icon: Icons.shield_rounded,
                  color: state.preferences.privacyLocked
                      ? PrivateDroidTheme.dangerRed
                      : PrivateDroidTheme.warningAmber,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick Actions',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => controller.selectNav(1),
                      icon: const Icon(Icons.qr_code_2_rounded),
                      label: const Text('Connect Android'),
                    ),
                    OutlinedButton.icon(
                      onPressed: state.isConnected
                          ? () => controller.selectNav(3)
                          : null,
                      icon: const Icon(Icons.cast_rounded),
                      label: const Text('Open Screen Mirroring'),
                    ),
                    OutlinedButton.icon(
                      onPressed: state.isConnected
                          ? controller.requestDeviceStatus
                          : null,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Refresh Phone Status'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => controller.selectNav(9),
                      icon: const Icon(Icons.security_rounded),
                      label: const Text('Privacy & Security'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recent Activity',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                if (state.logs.isEmpty)
                  const Text('No connection activity recorded yet.')
                else
                  ...state.logs.take(5).map(
                        (log) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.history_rounded),
                          title: Text('${log.deviceName} — ${log.event}'),
                          subtitle: Text(log.details),
                          trailing: Text(
                            '${log.timestamp.hour.toString().padLeft(2, '0')}:${log.timestamp.minute.toString().padLeft(2, '0')}',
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

class ConnectAndroidView extends StatelessWidget {
  const ConnectAndroidView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  Widget build(BuildContext context) {
    final session = state.pairingSession;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Connect Android via One-Time QR',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Scan this single-use, time-limited QR code with the PrivateDroid Companion Android app over the same Wi-Fi network.',
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    if (session != null && !session.isExpired && !session.used)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: QrImageView(
                          data: session.qrPayload,
                          version: QrVersions.auto,
                          size: 240,
                        ),
                      )
                    else
                      Container(
                        width: 240,
                        height: 240,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey),
                        ),
                        child: Text(
                          session?.used == true
                              ? 'QR Used\nGenerate New QR'
                              : 'QR Expired\nGenerate New QR',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      session == null
                          ? 'Generating...'
                          : session.isExpired
                              ? 'Expired'
                              : 'Expires in ${session.secondsRemaining}s',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: (session?.secondsRemaining ?? 0) < 30
                            ? PrivateDroidTheme.warningAmber
                            : PrivateDroidTheme.emerald,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => controller.regeneratePairingQr(),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Generate New QR'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pairing Details & Security',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 12),
                      _infoRow('Local Endpoint',
                          'ws://${session?.hostIp ?? "..."}:${state.port}/ws'),
                      _infoRow('Desktop Name', session?.desktopName ?? '-'),
                      _infoRow('Token Policy', 'Single-Use • 256-bit Random'),
                      _infoRow('Challenge-Response', 'SHA-256 Verified'),
                      _infoRow('Mutual Confirmation', 'Required on Android'),
                      const Divider(height: 28),
                      Text(
                        'Troubleshooting',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '1. Keep Windows PC and Android phone on the same Wi-Fi.\n'
                        '2. Allow port 8765 through Windows Defender Firewall.\n'
                        '3. Trusted phones reconnect automatically without scanning QR again.',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}

class MyAndroidView extends StatelessWidget {
  const MyAndroidView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  Widget build(BuildContext context) {
    final device = state.activeDevice;
    final status = state.deviceStatus;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'My Android',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            if (state.isConnected)
              FilledButton.icon(
                onPressed: controller.requestDeviceStatus,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh Info'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device?.deviceName ?? status.deviceName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                _row('Manufacturer / Model',
                    '${status.manufacturer} ${status.model}'),
                _row('Android Version', status.androidVersion),
                _row('Battery',
                    '${status.batteryPercent}% (${status.isCharging ? "Charging" : "Discharging"})'),
                _row('Wi-Fi Network', '${status.wifiSsid} (${status.ipAddress})'),
                _row('Orientation', status.orientation),
                _row('Screen Resolution',
                    '${status.screenWidth} x ${status.screenHeight}'),
                _row('Last Sync',
                    status.lastSyncedAt?.toLocal().toString() ?? 'Not synced'),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (device != null)
                      OutlinedButton.icon(
                        onPressed: () => _showRenameDialog(context, device.deviceId, device.deviceName),
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text('Rename Device'),
                      ),
                    if (state.isConnected)
                      OutlinedButton.icon(
                        onPressed: () => controller.openAndroidSettings('accessibility'),
                        icon: const Icon(Icons.accessibility_new_rounded),
                        label: const Text('Open Accessibility Settings'),
                      ),
                    if (state.isConnected)
                      FilledButton.tonalIcon(
                        onPressed: controller.disconnectAllSessions,
                        icon: const Icon(Icons.link_off_rounded),
                        label: const Text('Disconnect'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showRenameDialog(BuildContext context, String id, String currentName) {
    final textCtrl = TextEditingController(text: currentName);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Device'),
        content: TextField(
          controller: textCtrl,
          decoration: const InputDecoration(labelText: 'Device Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              controller.renameDevice(id, textCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 180,
            child: Text(k, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(v)),
        ],
      ),
    );
  }
}
