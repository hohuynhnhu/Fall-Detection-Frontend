import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/app_notification.dart';
import '../../models/fall_event.dart';
import '../../providers/fall_event_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/report_provider.dart';
import '../../repositories/fall_event_repository.dart';
import '../shared/video_player_sheet.dart';

// Filter options: null = tất cả, 'fall_alert' = té ngã, 'pose_alert' = tư thế
const _filterOptions = <String?, String>{
  null: 'Tất cả',
  'fall_alert': 'Té ngã',
  'pose_alert': 'Tư thế',
};

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String? _filterType;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final repo = context.read<FallEventRepository>();
      final provider = context.read<NotificationProvider>();
      provider.syncFromApi(repo);
      provider.syncPoseFromApi(repo);
    });
  }

  void _showDetail(BuildContext context, AppNotification notif) {
    final repo = context.read<FallEventRepository>();
    final fallProvider = context.read<FallEventProvider>();
    final reportProvider = context.read<ReportProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _NotificationDetailSheet(
        notification: notif,
        fallRepo: repo,
        fallProvider: fallProvider,
        reportProvider: reportProvider,
      ),
    );
  }

  Future<void> _refresh() async {
    final repo = context.read<FallEventRepository>();
    final provider = context.read<NotificationProvider>();
    await Future.wait([
      provider.syncFromApi(repo),
      provider.syncPoseFromApi(repo),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        centerTitle: false,
        actions: [
          Consumer<NotificationProvider>(
            builder: (_, provider, __) {
              if (provider.notifications.isEmpty) return const SizedBox.shrink();
              return PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (value) async {
                  if (value == 'read_all') {
                    await provider.markAllRead();
                  } else if (value == 'clear_all') {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Xóa tất cả'),
                        content: const Text(
                            'Xóa toàn bộ thông báo không thể hoàn tác.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Hủy'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  Theme.of(context).colorScheme.error,
                            ),
                            child: const Text('Xóa'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) await provider.clearAll();
                  }
                },
                itemBuilder: (_) => [
                  if (provider.unreadCount > 0)
                    const PopupMenuItem(
                      value: 'read_all',
                      child: Row(
                        children: [
                          Icon(Icons.done_all, size: 18),
                          SizedBox(width: 8),
                          Text('Đọc tất cả'),
                        ],
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'clear_all',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 18),
                        SizedBox(width: 8),
                        Text('Xóa tất cả'),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(
            selected: _filterType,
            onChanged: (v) => setState(() => _filterType = v),
          ),
          Expanded(
            child: Consumer<NotificationProvider>(
              builder: (context, provider, _) {
                final filtered = _filterType == null
                    ? provider.notifications
                    : provider.notifications
                        .where((n) => n.type == _filterType)
                        .toList();

                if (filtered.isEmpty) {
                  return _EmptyState(filterType: _filterType);
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final notif = filtered[index];
                      return _NotificationTile(
                        notification: notif,
                        onTap: () {
                          provider.markRead(notif.id);
                          _showDetail(context, notif);
                        },
                        onDismissed: () => provider.delete(notif.id),
                      );
                    },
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

// ── Filter bar ────────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final String? selected;
  final ValueChanged<String?> onChanged;

  const _FilterBar({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: _filterOptions.entries
            .map((e) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(e.value),
                    selected: selected == e.key,
                    onSelected: (_) => onChanged(e.key),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

// ── Notification tile ─────────────────────────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  const _NotificationTile({
    required this.notification,
    required this.onTap,
    required this.onDismissed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dismissible(
      key: ValueKey(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: theme.colorScheme.errorContainer,
        child: Icon(Icons.delete_outline,
            color: theme.colorScheme.onErrorContainer),
      ),
      onDismissed: (_) => onDismissed(),
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: notification.isRead
              ? null
              : theme.colorScheme.primary.withValues(alpha: 0.05),
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TypeIcon(type: notification.type),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: notification.isRead
                                  ? FontWeight.normal
                                  : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.body,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _timeAgo(notification.receivedAt),
                      style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.outline),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Type info helper ──────────────────────────────────────────────────────────

({IconData icon, Color color, String label}) _notifTypeInfo(
    BuildContext context, String type) {
  final primary = Theme.of(context).colorScheme.primary;
  final outline = Theme.of(context).colorScheme.outline;
  return switch (type) {
    'fall_alert' => (
        icon: Icons.warning_rounded,
        color: Colors.red,
        label: 'Cảnh báo té ngã',
      ),
    'pose_alert' => (
        icon: Icons.accessibility_new_rounded,
        color: Colors.blue,
        label: 'Tư thế bệnh nhân',
      ),
    'report_reply' => (
        icon: Icons.reply_rounded,
        color: Colors.orange,
        label: 'Phản hồi từ hỗ trợ',
      ),
    'admin_notification' => (
        icon: Icons.campaign_rounded,
        color: primary,
        label: 'Thông báo hệ thống',
      ),
    _ => (
        icon: Icons.notifications_outlined,
        color: outline,
        label: 'Thông báo',
      ),
  };
}

// ── Type icon ─────────────────────────────────────────────────────────────────

class _TypeIcon extends StatelessWidget {
  final String type;
  const _TypeIcon({required this.type});

  @override
  Widget build(BuildContext context) {
    final info = _notifTypeInfo(context, type);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: info.color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(info.icon, color: info.color, size: 22),
    );
  }
}

// ── Notification detail sheet ─────────────────────────────────────────────────

class _NotificationDetailSheet extends StatefulWidget {
  final AppNotification notification;
  final FallEventRepository fallRepo;
  final FallEventProvider fallProvider;
  final ReportProvider reportProvider;

  const _NotificationDetailSheet({
    required this.notification,
    required this.fallRepo,
    required this.fallProvider,
    required this.reportProvider,
  });

  @override
  State<_NotificationDetailSheet> createState() =>
      _NotificationDetailSheetState();
}

class _NotificationDetailSheetState extends State<_NotificationDetailSheet> {
  FallEvent? _fallEvent;
  bool _loadingFall = false;

  @override
  void initState() {
    super.initState();
    if (widget.notification.type == 'fall_alert') _loadFallEvent();
  }

  Future<void> _loadFallEvent() async {
    final rawId = widget.notification.id;
    // ID dạng "fall_{event_id}" — ws_ events không có video
    if (!rawId.startsWith('fall_')) return;
    final eventId = rawId.substring('fall_'.length);

    // Tìm trong danh sách đã load trước
    final cached = widget.fallProvider.events
        .where((e) => e.id == eventId)
        .firstOrNull;
    if (cached != null) {
      setState(() => _fallEvent = cached);
      return;
    }

    // Chưa có → load từ API rồi tìm
    setState(() => _loadingFall = true);
    try {
      final events = await widget.fallRepo.getFalls(pageSize: 50);
      final found = events.where((e) => e.id == eventId).firstOrNull;
      if (mounted) {
        setState(() {
          _fallEvent = found;
          _loadingFall = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingFall = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _notifTypeInfo(context, widget.notification.type);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (ctx, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Type badge + close
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: info.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(info.icon, size: 14, color: info.color),
                    const SizedBox(width: 4),
                    Text(
                      info.label,
                      style: TextStyle(
                        fontSize: 12,
                        color: info.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Title
          Text(
            widget.notification.title,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),

          // Body
          Text(
            'Nội dung',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              widget.notification.body,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 16),

          // Time
          Row(
            children: [
              Icon(Icons.access_time_rounded,
                  size: 14, color: theme.colorScheme.outline),
              const SizedBox(width: 6),
              Text(
                _formatDateTime(widget.notification.receivedAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),

          // Video section (chỉ hiện với fall_alert)
          if (widget.notification.type == 'fall_alert') ...[
            const SizedBox(height: 20),
            _buildVideoSection(context, theme),
          ],

          // CTA button
          ..._buildCta(context, widget.notification.type),
        ],
      ),
    );
  }

  Widget _buildVideoSection(BuildContext context, ThemeData theme) {
    if (_loadingFall) {
      return Container(
        height: 72,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    final clipUrl = _fallEvent?.clipUrl;
    final snapshotUrl = _fallEvent?.snapshotUrl;
    final hasClip = clipUrl != null && clipUrl.isNotEmpty;
    final hasSnapshot = snapshotUrl != null && snapshotUrl.isNotEmpty;

    if (!hasClip && !hasSnapshot) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.videocam_off_outlined,
                size: 20, color: theme.colorScheme.outline),
            const SizedBox(width: 10),
            Text(
              'Không có video cho sự kiện này',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: hasClip
          ? () => VideoPlayerSheet.show(
                context,
                clipUrl: clipUrl,
                cameraLabel:
                    _fallEvent?.cameraName ?? _fallEvent?.cameraId ?? '',
                datetimeVn: _fallEvent?.datetimeVn,
                velocity: _fallEvent?.velocity,
              )
          : null,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Thumbnail / snapshot
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: hasSnapshot
                ? Image.network(
                    snapshotUrl,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _blackPlaceholder(),
                  )
                : _blackPlaceholder(),
          ),
          // Play button overlay
          if (hasClip)
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 36),
            ),
        ],
      ),
    );
  }

  Widget _blackPlaceholder() => Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Icon(Icons.videocam_rounded, color: Colors.white38, size: 48),
        ),
      );

  Future<void> _showReportSheet(BuildContext context) async {
    final eventId = widget.notification.id.startsWith('fall_')
        ? widget.notification.id.substring('fall_'.length)
        : null;
    final datetime =
        _fallEvent?.datetimeVn ?? _formatDateTime(widget.notification.receivedAt);
    final cameraLabel =
        _fallEvent?.cameraName ?? _fallEvent?.cameraId ?? 'cam_0';

    final lines = [
      'Thời gian: $datetime',
      'Camera: $cameraLabel',
      if (eventId != null) 'ID sự kiện: $eventId',
      '',
      'Mô tả thêm:',
    ];

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FallReportSheet(
        prefillTitle: 'Báo cáo sự kiện té ngã',
        prefillDescription: lines.join('\n'),
        onSubmit: (category, title, desc) =>
            widget.reportProvider.submitReport(
          category: category,
          title: title,
          description: desc,
        ),
      ),
    );

    if (submitted == true && context.mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Báo cáo đã được gửi thành công'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  List<Widget> _buildCta(BuildContext context, String type) {
    final theme = Theme.of(context);
    return switch (type) {
      'fall_alert' => [
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              context.go('/history');
            },
            icon: const Icon(Icons.history_rounded),
            label: const Text('Xem toàn bộ lịch sử té ngã'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _showReportSheet(context),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Báo cáo sự cố này'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.orange,
              side: const BorderSide(color: Colors.orange),
            ),
          ),
        ],
      'pose_alert' => [
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              context.go('/history');
            },
            icon: const Icon(Icons.accessibility_new_rounded),
            label: const Text('Xem lịch sử tư thế'),
          ),
        ],
      'report_reply' => [
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              context.push('/settings/reports');
            },
            icon: const Icon(Icons.feedback_outlined),
            label: const Text('Xem phản hồi'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: theme.colorScheme.onPrimary,
            ),
          ),
        ],
      _ => [],
    };
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String? filterType;
  const _EmptyState({this.filterType});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, subtitle) = switch (filterType) {
      'fall_alert' => (
          Icons.warning_amber_rounded,
          'Chưa có thông báo té ngã nào',
        ),
      'pose_alert' => (
          Icons.accessibility_new_rounded,
          'Chưa có thông báo tư thế nào',
        ),
      _ => (
          Icons.notifications_none_rounded,
          'Thông báo té ngã, tư thế và phản hồi sẽ hiển thị ở đây',
        ),
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: theme.colorScheme.outlineVariant),
            const SizedBox(height: 16),
            Text(
              'Chưa có thông báo nào',
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Fall report form sheet ────────────────────────────────────────────────────

const _reportCategories = ['bug', 'feature', 'question', 'other'];
const _reportCategoryLabels = {
  'bug': 'Lỗi ứng dụng',
  'feature': 'Đề xuất tính năng',
  'question': 'Câu hỏi',
  'other': 'Khác',
};

class _FallReportSheet extends StatefulWidget {
  final String prefillTitle;
  final String prefillDescription;
  final Future<String?> Function(String category, String title, String desc)
      onSubmit;

  const _FallReportSheet({
    required this.prefillTitle,
    required this.prefillDescription,
    required this.onSubmit,
  });

  @override
  State<_FallReportSheet> createState() => __FallReportSheetState();
}

class __FallReportSheetState extends State<_FallReportSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  String _category = 'other';
  bool _isSaving = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.prefillTitle);
    _descCtrl = TextEditingController(text: widget.prefillDescription);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _submitError = null;
    });
    final error = await widget.onSubmit(
      _category,
      _titleCtrl.text.trim(),
      _descCtrl.text.trim(),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _isSaving = false;
        _submitError = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.flag_outlined,
                        color: Colors.orange, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'Báo cáo sự cố',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Nội dung sự kiện được điền sẵn, bạn có thể chỉnh sửa trước khi gửi.',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Loại báo cáo *',
                    prefixIcon: Icon(Icons.category_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: _reportCategories
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child:
                                Text(_reportCategoryLabels[c] ?? c),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề *',
                    prefixIcon: Icon(Icons.title_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.length < 5) return 'Tiêu đề cần ít nhất 5 ký tự';
                    if (s.length > 256) return 'Tiêu đề không vượt quá 256 ký tự';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  maxLines: 7,
                  minLines: 5,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả chi tiết *',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.length < 10) return 'Mô tả cần ít nhất 10 ký tự';
                    if (s.length > 2000) return 'Mô tả không vượt quá 2000 ký tự';
                    return null;
                  },
                ),
                if (_submitError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            color: theme.colorScheme.error, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _submitError!,
                            style: TextStyle(
                                color: theme.colorScheme.onErrorContainer),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed:
                            _isSaving ? null : () => Navigator.pop(context),
                        child: const Text('Hủy'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _isSaving ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.orange,
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Gửi báo cáo'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

String _timeAgo(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return 'Vừa xong';
  if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
  if (diff.inHours < 24) return '${diff.inHours} giờ trước';
  if (diff.inDays < 7) return '${diff.inDays} ngày trước';
  return '${dt.day}/${dt.month}/${dt.year}';
}

String _formatDateTime(DateTime dt) {
  final local = dt.toLocal();
  final h = local.hour.toString().padLeft(2, '0');
  final m = local.minute.toString().padLeft(2, '0');
  return '$h:$m  ${local.day}/${local.month}/${local.year}';
}
