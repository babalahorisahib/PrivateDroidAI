import 'package:flutter/material.dart';
import '../core/desktop_controller.dart';
import '../theme/app_theme.dart';

class ScreenMirrorView extends StatefulWidget {
  const ScreenMirrorView({
    super.key,
    required this.state,
    required this.controller,
  });

  final DesktopAppState state;
  final DesktopController controller;

  @override
  State<ScreenMirrorView> createState() => _ScreenMirrorViewState();
}

class _ScreenMirrorViewState extends State<ScreenMirrorView> {
  final TextEditingController _inputController = TextEditingController();
  bool _isFullscreen = false;
  Offset? _dragStartLocal;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mirror = widget.state.mirror;
    final status = widget.state.deviceStatus;
    final isLandscape = status.orientation == 'landscape';
    final aspectRatio = isLandscape ? 16 / 9 : 9 / 19.5;

    return Padding(
      padding: EdgeInsets.all(_isFullscreen ? 8 : 20),
      child: Column(
        children: [
          _buildToolbar(context),
          const SizedBox(height: 12),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: aspectRatio,
                      child: LayoutBuilder(
                        builder: (context, box) {
                          return GestureDetector(
                            onTapDown: widget.state.isConnected
                                ? (details) {
                                    final nx = (details.localPosition.dx /
                                            box.maxWidth)
                                        .clamp(0.0, 1.0);
                                    final ny = (details.localPosition.dy /
                                            box.maxHeight)
                                        .clamp(0.0, 1.0);
                                    widget.controller.sendTap(nx, ny);
                                  }
                                : null,
                            onPanStart: (details) =>
                                _dragStartLocal = details.localPosition,
                            onPanEnd: widget.state.isConnected
                                ? (details) {
                                    if (_dragStartLocal == null) return;
                                    final start = _dragStartLocal!;
                                    final end = start +
                                        details.velocity.pixelsPerSecond * 0.05;
                                    widget.controller.sendSwipe(
                                      (start.dx / box.maxWidth).clamp(0.0, 1.0),
                                      (start.dy / box.maxHeight).clamp(0.0, 1.0),
                                      (end.dx / box.maxWidth).clamp(0.0, 1.0),
                                      (end.dy / box.maxHeight).clamp(0.0, 1.0),
                                    );
                                    _dragStartLocal = null;
                                  }
                                : null,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.grey.shade800,
                                  width: 3,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: mirror.latestFrame != null
                                  ? Image.memory(
                                      mirror.latestFrame!,
                                      fit: BoxFit.contain,
                                      gaplessPlayback: true,
                                    )
                                  : Center(
                                      child: Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.phonelink_rounded,
                                              size: 54,
                                              color: Colors.white54,
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              widget.state.isConnected
                                                  ? 'Press "Start Mirroring" and approve MediaProjection on your Android phone.'
                                                  : 'Connect your Android phone first.',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                if (!_isFullscreen) ...[
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 280,
                    child: _buildControlsPanel(context),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(BuildContext context) {
    final mirror = widget.state.mirror;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: widget.state.isConnected
                  ? () => widget.controller.sendMirrorControl(
                        mirror.isStreaming ? 'stop' : 'start',
                      )
                  : null,
              icon: Icon(
                mirror.isStreaming
                    ? Icons.stop_circle_rounded
                    : Icons.play_circle_fill_rounded,
              ),
              label: Text(mirror.isStreaming ? 'Stop' : 'Start Mirroring'),
            ),
            if (mirror.isStreaming)
              OutlinedButton.icon(
                onPressed: () => widget.controller.sendMirrorControl(
                  mirror.isPaused ? 'resume' : 'pause',
                ),
                icon: Icon(
                  mirror.isPaused ? Icons.play_arrow : Icons.pause_rounded,
                ),
                label: Text(mirror.isPaused ? 'Resume' : 'Pause'),
              ),
            DropdownButton<String>(
              value: mirror.quality,
              items: const [
                DropdownMenuItem(value: 'low', child: Text('Quality: Low')),
                DropdownMenuItem(value: 'medium', child: Text('Quality: Medium')),
                DropdownMenuItem(value: 'high', child: Text('Quality: High')),
              ],
              onChanged: widget.state.isConnected
                  ? (q) {
                      if (q != null) {
                        widget.controller.sendMirrorControl('quality', quality: q);
                      }
                    }
                  : null,
            ),
            Chip(label: Text('${mirror.fps} FPS')),
            Chip(label: Text('${mirror.latencyMs} ms')),
            IconButton(
              tooltip: _isFullscreen ? 'Exit Fullscreen' : 'Fullscreen',
              onPressed: () => setState(() => _isFullscreen = !_isFullscreen),
              icon: Icon(
                _isFullscreen
                    ? Icons.fullscreen_exit_rounded
                    : Icons.fullscreen_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsPanel(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Remote Controls',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Back',
                  onPressed: widget.state.isConnected
                      ? () => widget.controller.sendSystemKey('back')
                      : null,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                IconButton.filledTonal(
                  tooltip: 'Home',
                  onPressed: widget.state.isConnected
                      ? () => widget.controller.sendSystemKey('home')
                      : null,
                  icon: const Icon(Icons.home_rounded),
                ),
                IconButton.filledTonal(
                  tooltip: 'Recents',
                  onPressed: widget.state.isConnected
                      ? () => widget.controller.sendSystemKey('recents')
                      : null,
                  icon: const Icon(Icons.view_carousel_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _inputController,
              enabled: widget.state.isConnected,
              decoration: const InputDecoration(
                labelText: 'Send Text to Android',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (val) {
                widget.controller.sendTextInput(val);
                _inputController.clear();
              },
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: widget.state.isConnected
                  ? () {
                      widget.controller.sendTextInput(_inputController.text);
                      _inputController.clear();
                    }
                  : null,
              child: const Text('Send Text'),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: PrivateDroidTheme.warningAmber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Android OS Note: Remote touch & Back/Home require opt-in Accessibility permission. Protected (FLAG_SECURE/DRM) apps appear black by design.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
