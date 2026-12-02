import 'package:flutter/material.dart';
import '../core/desktop_controller.dart';

class ApplicationsView extends StatefulWidget {
  const ApplicationsView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  State<ApplicationsView> createState() => _ApplicationsViewState();
}

class _ApplicationsViewState extends State<ApplicationsView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.state.apps
        .where((app) =>
            app.appName.toLowerCase().contains(_query.toLowerCase()) ||
            app.packageName.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Applications',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              FilledButton.icon(
                onPressed: widget.state.isConnected
                    ? widget.controller.requestAppsList
                    : null,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh Apps'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Displays permitted launcher applications on your Android phone. Banking workflows and private app data are excluded.',
          ),
          const SizedBox(height: 14),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Search installed apps...',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      widget.state.isConnected
                          ? 'Click "Refresh Apps" to load permitted apps from your phone.'
                          : 'Connect your Android phone first.',
                    ),
                  )
                : GridView.builder(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 260,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 2.1,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final app = filtered[index];
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.apps_rounded),
                          ),
                          title: Text(
                            app.appName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            app.packageName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: IconButton(
                            tooltip: 'Launch App',
                            icon: const Icon(Icons.open_in_new_rounded),
                            onPressed: widget.state.isConnected
                                ? () => widget.controller.launchApp(app.packageName)
                                : null,
                          ),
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

class NotificationsView extends StatefulWidget {
  const NotificationsView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  String _selectedApp = 'All';

  @override
  Widget build(BuildContext context) {
    final prefs = widget.state.preferences;
    final appNames = {
      'All',
      ...widget.state.notifications.map((n) => n.appName),
    }.toList();

    final items = widget.state.notifications.where((n) {
      if (_selectedApp == 'All') return true;
      return n.appName == _selectedApp;
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Notification Center',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              Switch(
                value: prefs.notificationSyncEnabled,
                onChanged: (val) => widget.controller.updatePreferences(
                  prefs.copyWith(notificationSyncEnabled: val),
                ),
              ),
              const SizedBox(width: 6),
              const Text('Sync Enabled'),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Checkbox(
                value: prefs.hideNotificationPreviews,
                onChanged: (val) => widget.controller.updatePreferences(
                  prefs.copyWith(hideNotificationPreviews: val ?? true),
                ),
              ),
              const Text(
                'Hide sensitive previews by default (OTP & banking notifications are always filtered)',
              ),
              const Spacer(),
              DropdownButton<String>(
                value: appNames.contains(_selectedApp) ? _selectedApp : 'All',
                items: appNames
                    .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedApp = v ?? 'All'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: !prefs.notificationSyncEnabled
                ? const Center(
                    child: Text(
                      'Notification synchronization is OFF by default for privacy.\nToggle "Sync Enabled" above and grant Notification Access on Android.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : items.isEmpty
                    ? const Center(
                        child: Text('No permitted notifications received yet.'),
                      )
                    : ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return Card(
                            child: ListTile(
                              leading: const Icon(Icons.notifications_active_rounded),
                              title: Text('${item.appName} • ${item.title}'),
                              subtitle: Text(
                                prefs.hideNotificationPreviews
                                    ? 'Preview hidden (Privacy Default)'
                                    : item.preview,
                              ),
                              trailing: IconButton(
                                tooltip: 'Dismiss',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () =>
                                    widget.controller.dismissNotification(item.id),
                              ),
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
