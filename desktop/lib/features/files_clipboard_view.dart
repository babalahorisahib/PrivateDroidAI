import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/desktop_controller.dart';

class FileManagerView extends StatelessWidget {
  const FileManagerView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  Future<void> _pickAndUpload(BuildContext context) async {
    final result = await FilePicker.pickFiles();
    if (result.isEmpty || result.single.path == null) return;
    final file = File(result.single.path!);
    await controller.uploadLocalFile(file);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'File Manager (Authorized SAF)',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: state.isConnected
                    ? () => controller.requestSafFolder()
                    : null,
                icon: const Icon(Icons.folder_open_rounded),
                label: const Text('Browse Android Folder'),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: state.isConnected ? () => _pickAndUpload(context) : null,
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Send File to Phone'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Uses Android Storage Access Framework (SAF). Only folders you explicitly authorize on Android are accessible.',
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Card(
                    child: state.remoteFiles.isEmpty
                        ? Center(
                            child: Text(
                              state.isConnected
                                  ? 'Authorize a folder in Android Companion -> File Access, then click "Browse Android Folder".'
                                  : 'Connect your Android phone first.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: state.remoteFiles.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final entry = state.remoteFiles[index];
                              return ListTile(
                                leading: Icon(
                                  entry.isDirectory
                                      ? Icons.folder_rounded
                                      : Icons.insert_drive_file_rounded,
                                ),
                                title: Text(entry.name),
                                subtitle: Text(
                                  entry.isDirectory
                                      ? 'Folder'
                                      : '${(entry.sizeBytes / 1024).toStringAsFixed(1)} KB',
                                ),
                                trailing: entry.isDirectory
                                    ? null
                                    : IconButton(
                                        tooltip: 'Download to Windows',
                                        icon: const Icon(Icons.download_rounded),
                                        onPressed: () =>
                                            controller.downloadRemoteFile(entry),
                                      ),
                              );
                            },
                          ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Transfer Queue & History',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          Expanded(
                            child: state.transfers.isEmpty
                                ? const Center(child: Text('No transfers yet.'))
                                : ListView.builder(
                                    itemCount: state.transfers.length,
                                    itemBuilder: (context, index) {
                                      final t = state.transfers[index];
                                      return ListTile(
                                        dense: true,
                                        leading: Icon(
                                          t.direction == 'upload'
                                              ? Icons.upload_rounded
                                              : Icons.download_rounded,
                                        ),
                                        title: Text(t.fileName),
                                        subtitle: Text(
                                          '${t.status} • ${(t.sizeBytes / 1024).toStringAsFixed(1)} KB',
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ClipboardView extends StatefulWidget {
  const ClipboardView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  State<ClipboardView> createState() => _ClipboardViewState();
}

class _ClipboardViewState extends State<ClipboardView> {
  final TextEditingController _clipCtrl = TextEditingController();

  @override
  void dispose() {
    _clipCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = widget.state.preferences;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Clipboard Synchronization',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            Switch(
              value: prefs.clipboardSyncEnabled,
              onChanged: (val) => widget.controller.updatePreferences(
                prefs.copyWith(clipboardSyncEnabled: val),
              ),
            ),
            const SizedBox(width: 6),
            const Text('Clipboard Sync'),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Disabled by default. Never automatically transmits passwords, OTPs, or PINs. Android 10+ restricts background clipboard reads.',
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _clipCtrl,
                  enabled: prefs.clipboardSyncEnabled && widget.state.isConnected,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Text to send to Android clipboard',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed:
                          prefs.clipboardSyncEnabled && widget.state.isConnected
                              ? () => widget.controller.sendClipboard(_clipCtrl.text)
                              : null,
                      icon: const Icon(Icons.send_rounded),
                      label: const Text('Send to Android'),
                    ),
                    OutlinedButton.icon(
                      onPressed: prefs.clipboardSyncEnabled
                          ? () async {
                              final data =
                                  await Clipboard.getData(Clipboard.kTextPlain);
                              if (data?.text != null) {
                                _clipCtrl.text = data!.text!;
                              }
                            }
                          : null,
                      icon: const Icon(Icons.paste_rounded),
                      label: const Text('Load Windows Clipboard'),
                    ),
                  ],
                ),
                const Divider(height: 28),
                Text(
                  'Last Synced Text:',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                SelectableText(
                  widget.state.lastClipboardText.isEmpty
                      ? '(None)'
                      : widget.state.lastClipboardText,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
