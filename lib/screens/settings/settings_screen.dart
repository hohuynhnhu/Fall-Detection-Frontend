import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/feature_config.dart';
import '../../models/threshold_config.dart';
import '../../providers/feature_provider.dart';
import '../../providers/live_status_provider.dart';
import '../../providers/threshold_provider.dart';
import 'widgets/camera_config_card.dart';
import 'widgets/threshold_slider.dart';

class SettingsScreen extends StatefulWidget {
  final String? fcmToken;

  const SettingsScreen({super.key, this.fcmToken});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _selectedCameraId;

  ThresholdConfig? _thresholdDraft;
  FeatureConfig? _featureDraft;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    final tp = context.read<ThresholdProvider>();
    final fp = context.read<FeatureProvider>();
    await Future.wait([
      tp.loadConfig(cameraId: _selectedCameraId),
      fp.loadConfig(cameraId: _selectedCameraId),
    ]);
    if (!mounted) return;
    setState(() {
      _thresholdDraft = tp.config;
      _featureDraft = fp.config;
    });
  }

  Future<void> _saveThresholds() async {
    if (_thresholdDraft == null) return;
    final ok = await context.read<ThresholdProvider>().saveConfig(
          _thresholdDraft!,
          cameraId: _selectedCameraId,
        );
    if (!mounted) return;
    _showSnack(ok ? 'Thresholds saved' : 'Failed to save thresholds', ok);
    if (ok) setState(() => _thresholdDraft = context.read<ThresholdProvider>().config);
  }

  Future<void> _saveFeatures() async {
    if (_featureDraft == null) return;
    final ok = await context.read<FeatureProvider>().saveConfig(
          _featureDraft!,
          cameraId: _selectedCameraId,
        );
    if (!mounted) return;
    _showSnack(ok ? 'Features saved' : 'Failed to save features', ok);
    if (ok) setState(() => _featureDraft = context.read<FeatureProvider>().config);
  }

  Future<void> _resetThresholds() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Thresholds'),
        content: const Text('Reset all thresholds to default values?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final ok = await context.read<ThresholdProvider>().resetThresholds(
          cameraId: _selectedCameraId,
        );
    if (!mounted) return;
    _showSnack(ok ? 'Thresholds reset to defaults' : 'Reset failed', ok);
    if (ok) setState(() => _thresholdDraft = context.read<ThresholdProvider>().config);
  }

  void _showSnack(String msg, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            success ? Colors.green : Theme.of(context).colorScheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cameras = context
        .watch<LiveStatusProvider>()
        .cameraStates
        .map((s) => s.cameraId)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: false,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.toggle_on_outlined), text: 'Features'),
            Tab(icon: Icon(Icons.tune), text: 'Thresholds'),
          ],
        ),
      ),
      body: Column(
        children: [
          _CameraSelector(
            cameras: cameras,
            selected: _selectedCameraId,
            onChanged: (id) {
              setState(() {
                _selectedCameraId = id;
                _thresholdDraft = null;
                _featureDraft = null;
              });
              _loadAll();
            },
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _FeaturesTab(
                  draft: _featureDraft,
                  onDraftChanged: (d) => setState(() => _featureDraft = d),
                  onSave: _saveFeatures,
                  onRetry: _loadAll,
                ),
                _ThresholdsTab(
                  draft: _thresholdDraft,
                  onDraftChanged: (d) => setState(() => _thresholdDraft = d),
                  onSave: _saveThresholds,
                  onReset: _resetThresholds,
                  onRetry: _loadAll,
                  fcmToken: widget.fcmToken,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Camera selector ────────────────────────────────────────────────────────

class _CameraSelector extends StatelessWidget {
  final List<String> cameras;
  final String? selected;
  final ValueChanged<String?> onChanged;

  const _CameraSelector({
    required this.cameras,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (cameras.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surfaceContainerLow,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.videocam_rounded,
              size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text('Camera:', style: theme.textTheme.bodyMedium),
          const SizedBox(width: 12),
          DropdownButton<String?>(
            value: selected,
            isDense: true,
            underline: const SizedBox.shrink(),
            items: [
              const DropdownMenuItem(value: null, child: Text('(global)')),
              ...cameras.map(
                (id) => DropdownMenuItem(value: id, child: Text(id)),
              ),
            ],
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

// ─── Features tab ────────────────────────────────────────────────────────────

class _FeaturesTab extends StatelessWidget {
  final FeatureConfig? draft;
  final ValueChanged<FeatureConfig> onDraftChanged;
  final VoidCallback onSave;
  final VoidCallback onRetry;

  const _FeaturesTab({
    required this.draft,
    required this.onDraftChanged,
    required this.onSave,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<FeatureProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && draft == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error != null && draft == null) {
          return _ErrorView(error: provider.error!, onRetry: onRetry);
        }
        if (draft == null) return const SizedBox.shrink();

        final theme = Theme.of(context);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.toggle_on_outlined,
                              color: theme.colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Detection Features',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _FeatureSwitch(
                        label: 'Face Recognition',
                        description:
                            'Identify registered persons via face detection',
                        value: draft!.enableFaceRecognition,
                        onChanged: (v) => onDraftChanged(
                            draft!.copyWith(enableFaceRecognition: v)),
                      ),
                      const Divider(height: 1),
                      _FeatureSwitch(
                        label: 'Sound Detection',
                        description: 'Listen for distress sounds after a fall',
                        value: draft!.enableSoundDetection,
                        onChanged: (v) => onDraftChanged(
                            draft!.copyWith(enableSoundDetection: v)),
                      ),
                      const Divider(height: 1),
                      _FeatureSwitch(
                        label: 'Sleep as Fall',
                        description:
                            'Treat prolonged lying as a fall event',
                        value: draft!.sleepAsFall,
                        onChanged: (v) =>
                            onDraftChanged(draft!.copyWith(sleepAsFall: v)),
                      ),
                      if (draft!.enableSoundDetection) ...[
                        const Divider(height: 32),
                        ThresholdSlider(
                          label: 'Sound Listen Duration',
                          description:
                              'Seconds to listen for distress sound after detection',
                          value: draft!.soundListenSeconds,
                          min: 1.0,
                          max: 30.0,
                          divisions: 58,
                          unit: 's',
                          onChanged: (v) => onDraftChanged(
                              draft!.copyWith(soundListenSeconds: v)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: provider.isSaving ? null : onSave,
                icon: provider.isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded),
                label: const Text('Save Features'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FeatureSwitch extends StatelessWidget {
  final String label;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _FeatureSwitch({
    required this.label,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      title: Text(label, style: theme.textTheme.bodyLarge),
      subtitle: Text(
        description,
        style: theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}

// ─── Thresholds tab ───────────────────────────────────────────────────────────

class _ThresholdsTab extends StatelessWidget {
  final ThresholdConfig? draft;
  final ValueChanged<ThresholdConfig> onDraftChanged;
  final VoidCallback onSave;
  final VoidCallback onReset;
  final VoidCallback onRetry;
  final String? fcmToken;

  const _ThresholdsTab({
    required this.draft,
    required this.onDraftChanged,
    required this.onSave,
    required this.onReset,
    required this.onRetry,
    required this.fcmToken,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<ThresholdProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && draft == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.error != null && draft == null) {
          return _ErrorView(error: provider.error!, onRetry: onRetry);
        }
        if (draft == null) return const SizedBox.shrink();

        final busy = provider.isSaving || provider.isResetting;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DeviceInfoCard(fcmToken: fcmToken),
              const SizedBox(height: 16),

              // Fall thresholds
              _ThresholdCard(
                title: 'Fall Detection',
                icon: Icons.warning_amber_rounded,
                children: [
                  ThresholdSlider(
                    label: 'Body Angle (Lying)',
                    description: 'Tilt angle below which body is considered lying',
                    value: draft!.bodyAngleLying,
                    min: 10,
                    max: 90,
                    divisions: 80,
                    unit: '°',
                    onChanged: (v) =>
                        onDraftChanged(draft!.copyWith(bodyAngleLying: v)),
                  ),
                  const Divider(height: 32),
                  ThresholdSlider(
                    label: 'Body Angle (Sitting)',
                    description: 'Tilt angle below which body is considered sitting',
                    value: draft!.bodyAngleSitting,
                    min: 10,
                    max: 80,
                    divisions: 70,
                    unit: '°',
                    onChanged: (v) =>
                        onDraftChanged(draft!.copyWith(bodyAngleSitting: v)),
                  ),
                  const Divider(height: 32),
                  ThresholdSlider(
                    label: 'Aspect Ratio (Lying)',
                    description: 'Width/height ratio threshold for lying detection',
                    value: draft!.aspectRatioLying,
                    min: 0.1,
                    max: 2.0,
                    divisions: 38,
                    unit: '',
                    onChanged: (v) =>
                        onDraftChanged(draft!.copyWith(aspectRatioLying: v)),
                  ),
                  const Divider(height: 32),
                  ThresholdSlider(
                    label: 'Fall Velocity',
                    description: 'Minimum velocity to trigger fall detection',
                    value: draft!.fallVelocityThreshold,
                    min: 10,
                    max: 300,
                    divisions: 58,
                    unit: '',
                    onChanged: (v) =>
                        onDraftChanged(draft!.copyWith(fallVelocityThreshold: v)),
                  ),
                  const Divider(height: 32),
                  ThresholdSlider(
                    label: 'Fall Confirm Frames',
                    description: 'Consecutive frames required to confirm a fall',
                    value: draft!.fallConfirmFrames.toDouble(),
                    min: 1,
                    max: 30,
                    divisions: 29,
                    unit: 'f',
                    onChanged: (v) => onDraftChanged(
                        draft!.copyWith(fallConfirmFrames: v.round())),
                  ),
                  const Divider(height: 32),
                  ThresholdSlider(
                    label: 'Fall History Window',
                    description: 'Frame window used to assess fall trajectory',
                    value: draft!.fallHistoryWindow.toDouble(),
                    min: 2,
                    max: 60,
                    divisions: 58,
                    unit: 'f',
                    onChanged: (v) => onDraftChanged(
                        draft!.copyWith(fallHistoryWindow: v.round())),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Sleep thresholds
              _ThresholdCard(
                title: 'Sleep Detection',
                icon: Icons.bedtime_outlined,
                children: [
                  ThresholdSlider(
                    label: 'Sleep Confirm Frames',
                    description: 'Frames of stillness before declaring sleep',
                    value: draft!.sleepConfirmFrames.toDouble(),
                    min: 5,
                    max: 150,
                    divisions: 29,
                    unit: 'f',
                    onChanged: (v) => onDraftChanged(
                        draft!.copyWith(sleepConfirmFrames: v.round())),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Walk thresholds
              _ThresholdCard(
                title: 'Walk Detection',
                icon: Icons.directions_walk_rounded,
                children: [
                  ThresholdSlider(
                    label: 'Walk Velocity',
                    description: 'Minimum velocity to classify motion as walking',
                    value: draft!.walkVelocityThreshold,
                    min: 1,
                    max: 100,
                    divisions: 99,
                    unit: '',
                    onChanged: (v) =>
                        onDraftChanged(draft!.copyWith(walkVelocityThreshold: v)),
                  ),
                  const Divider(height: 32),
                  ThresholdSlider(
                    label: 'Knee Lift Threshold',
                    description: 'Minimum knee lift ratio to detect walking gait',
                    value: draft!.walkKneeLiftThreshold,
                    min: 0.01,
                    max: 0.5,
                    divisions: 49,
                    unit: '',
                    onChanged: (v) =>
                        onDraftChanged(draft!.copyWith(walkKneeLiftThreshold: v)),
                  ),
                  const Divider(height: 32),
                  ThresholdSlider(
                    label: 'Alternating Window',
                    description: 'Frame window to detect alternating leg movement',
                    value: draft!.walkAlternatingWindow.toDouble(),
                    min: 2,
                    max: 20,
                    divisions: 18,
                    unit: 'f',
                    onChanged: (v) => onDraftChanged(
                        draft!.copyWith(walkAlternatingWindow: v.round())),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Camera / model settings
              _ThresholdCard(
                title: 'Camera & Model',
                icon: Icons.videocam_rounded,
                children: [
                  ThresholdSlider(
                    label: 'Camera Index',
                    description: 'Physical camera index on the desktop device',
                    value: draft!.cameraIndex.toDouble(),
                    min: 0,
                    max: 5,
                    divisions: 5,
                    unit: '',
                    onChanged: (v) =>
                        onDraftChanged(draft!.copyWith(cameraIndex: v.round())),
                  ),
                  const Divider(height: 32),
                  ThresholdSlider(
                    label: 'Model Complexity',
                    description: 'Pose model complexity (0=lite, 1=full, 2=heavy)',
                    value: draft!.modelComplexity.toDouble(),
                    min: 0,
                    max: 2,
                    divisions: 2,
                    unit: '',
                    onChanged: (v) =>
                        onDraftChanged(draft!.copyWith(modelComplexity: v.round())),
                  ),
                  const Divider(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Flip Horizontal',
                        style: Theme.of(context).textTheme.bodyLarge),
                    subtitle: Text(
                      'Mirror the camera feed horizontally',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    value: draft!.flipHorizontal,
                    onChanged: (v) =>
                        onDraftChanged(draft!.copyWith(flipHorizontal: v)),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              FilledButton.icon(
                onPressed: busy ? null : onSave,
                icon: provider.isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded),
                label: const Text('Save Thresholds'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: busy ? null : onReset,
                icon: provider.isResetting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.restore_rounded),
                label: const Text('Reset to Defaults'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(color: Theme.of(context).colorScheme.error),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _ThresholdCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _ThresholdCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

// ─── Shared error view ────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
          const SizedBox(height: 12),
          Text(error, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
