import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/feature_config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/contact_provider.dart';
import '../../providers/family_member_provider.dart';
import '../../providers/feature_provider.dart';
import '../../providers/live_status_provider.dart';
import 'widgets/camera_config_card.dart';
import 'widgets/threshold_slider.dart';

class SettingsScreen extends StatefulWidget {
  final String? fcmToken;

  const SettingsScreen({super.key, this.fcmToken});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _selectedCameraId;
  FeatureConfig? _featureDraft;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  Future<void> _loadAll() async {
    final fp = context.read<FeatureProvider>();
    await fp.loadConfig(cameraId: _selectedCameraId);
    if (!mounted) return;
    setState(() => _featureDraft = fp.config);
  }

  Future<void> _saveFeatures() async {
    if (_featureDraft == null) return;
    final ok = await context.read<FeatureProvider>().saveConfig(
          _featureDraft!,
          cameraId: _selectedCameraId,
        );
    if (!mounted) return;
    _showSnack(ok ? 'Đã lưu cài đặt' : 'Lưu thất bại', ok);
    if (ok) setState(() => _featureDraft = context.read<FeatureProvider>().config);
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
        title: const Text('Cài đặt'),
        centerTitle: false,
      ),
      body: Column(
        children: [
          _ProfileNavTile(),
          _FamilyNavTile(),
          _ContactsNavTile(),
          _ReportsNavTile(),
          _CameraSelector(
            cameras: cameras,
            selected: _selectedCameraId,
            onChanged: (id) {
              setState(() {
                _selectedCameraId = id;
                _featureDraft = null;
              });
              _loadAll();
            },
          ),
          Expanded(
            child: _FeaturesSection(
              draft: _featureDraft,
              fcmToken: widget.fcmToken,
              onDraftChanged: (d) => setState(() => _featureDraft = d),
              onSave: _saveFeatures,
              onRetry: _loadAll,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Profile nav tile ────────────────────────────────────────────────────────

class _ProfileNavTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.watch<AuthProvider>().user;
    return InkWell(
      onTap: () => context.push('/settings/profile'),
      child: Container(
        color: theme.colorScheme.surfaceContainerLow,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.person_outline,
                size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tài khoản',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    user?.fullName?.isNotEmpty == true
                        ? user!.fullName!
                        : (user?.email ?? ''),
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

// ─── Family nav tile ─────────────────────────────────────────────────────────

class _FamilyNavTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = context.watch<FamilyMemberProvider>().members.length;
    return InkWell(
      onTap: () => context.push('/settings/family'),
      child: Container(
        color: theme.colorScheme.surfaceContainerLow,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.people_outline,
                size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Theo dõi người thân',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    count == 0
                        ? 'Chưa có người thân nào được đăng ký'
                        : '$count người thân đã đăng ký',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

// ─── Contacts nav tile ───────────────────────────────────────────────────────

class _ContactsNavTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = context.watch<ContactProvider>().contacts.length;
    return InkWell(
      onTap: () => context.push('/settings/contacts'),
      child: Container(
        color: theme.colorScheme.surfaceContainerLow,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.notifications_active_outlined,
                size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Số nhận thông báo',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '$count/5 số đã đăng ký',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

// ─── Reports nav tile ─────────────────────────────────────────────────────────

class _ReportsNavTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => context.push('/settings/reports'),
      child: Container(
        color: theme.colorScheme.surfaceContainerLow,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.feedback_outlined,
                size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Phản hồi & Hỗ trợ',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Báo lỗi, đề xuất tính năng hoặc đặt câu hỏi',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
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
              const DropdownMenuItem(value: null, child: Text('(Tất cả)')),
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

// ─── Features section ────────────────────────────────────────────────────────

class _FeaturesSection extends StatelessWidget {
  final FeatureConfig? draft;
  final String? fcmToken;
  final ValueChanged<FeatureConfig> onDraftChanged;
  final VoidCallback onSave;
  final VoidCallback onRetry;

  const _FeaturesSection({
    required this.draft,
    required this.fcmToken,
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
              DeviceInfoCard(fcmToken: fcmToken),
              const SizedBox(height: 16),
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
                            'Tính năng phát hiện',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _FeatureSwitch(
                        label: 'Nhận diện khuôn mặt',
                        description:
                            'Nhận diện người dùng đã đăng ký qua khuôn mặt',
                        value: draft!.enableFaceRecognition,
                        onChanged: (v) => onDraftChanged(
                            draft!.copyWith(enableFaceRecognition: v)),
                      ),
                      const Divider(height: 1),
                      _FeatureSwitch(
                        label: 'Phát hiện âm thanh',
                        description:
                            'Nghe âm thanh cầu cứu sau khi phát hiện té ngã',
                        value: draft!.enableSoundDetection,
                        onChanged: (v) => onDraftChanged(
                            draft!.copyWith(enableSoundDetection: v)),
                      ),
                      const Divider(height: 1),
                      _FeatureSwitch(
                        label: 'Nằm lâu là té ngã',
                        description:
                            'Coi việc nằm lâu không cử động là sự kiện té ngã',
                        value: draft!.sleepAsFall,
                        onChanged: (v) =>
                            onDraftChanged(draft!.copyWith(sleepAsFall: v)),
                      ),
                      if (draft!.enableSoundDetection) ...[
                        const Divider(height: 32),
                        ThresholdSlider(
                          label: 'Thời gian nghe âm thanh',
                          description:
                              'Số giây nghe âm thanh cầu cứu sau khi phát hiện té ngã',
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
                label: const Text('Lưu cài đặt'),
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
          FilledButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ),
    );
  }
}
