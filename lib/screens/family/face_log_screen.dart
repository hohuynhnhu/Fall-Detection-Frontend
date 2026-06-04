import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/face_log.dart';
import '../../providers/face_log_provider.dart';

class FaceLogScreen extends StatefulWidget {
  const FaceLogScreen({super.key});

  @override
  State<FaceLogScreen> createState() => _FaceLogScreenState();
}

class _FaceLogScreenState extends State<FaceLogScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<FaceLogProvider>();
      p.loadSummary();
      p.loadLogs();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<FaceLogProvider>().loadMore();
    }
  }

  Future<void> _onRefresh() async {
    await context.read<FaceLogProvider>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch sử nhận diện'),
        centerTitle: false,
      ),
      body: Consumer<FaceLogProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.logs.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.logs.isEmpty) {
            return _ErrorView(
              error: provider.error!,
              onRetry: () {
                provider.loadSummary();
                provider.loadLogs();
              },
            );
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // ── Summary card ─────────────────────────────────────────────
                if (provider.summary != null &&
                    provider.summary!.members.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _SummaryCard(summary: provider.summary!),
                  ),

                // ── Log list ──────────────────────────────────────────────────
                if (provider.logs.isEmpty)
                  SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.face_retouching_off_rounded,
                            size: 64,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant
                                .withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Chưa có lượt nhận diện nào',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (index == provider.logs.length) {
                          return provider.hasMore
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                      child: CircularProgressIndicator()),
                                )
                              : const SizedBox(height: 24);
                        }
                        return _FaceLogTile(log: provider.logs[index]);
                      },
                      childCount: provider.logs.length + 1,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}


// ── Summary card ──────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final FaceLogSummary summary;

  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.today_rounded,
                    size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Text(
                  'Hôm nay — ${summary.date}',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(color: theme.colorScheme.primary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: summary.members
                  .map((m) => _SummaryChip(item: m))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}


class _SummaryChip extends StatelessWidget {
  final FaceLogSummaryItem item;

  const _SummaryChip({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initials =
        item.name.trim().isEmpty ? '?' : item.name.trim()[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: item.isPatient
            ? theme.colorScheme.errorContainer
            : theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: item.isPatient
                ? theme.colorScheme.error
                : theme.colorScheme.primary,
            child: Text(
              initials,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            item.name,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: item.isPatient
                  ? theme.colorScheme.onErrorContainer
                  : theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: item.isPatient
                  ? theme.colorScheme.error
                  : theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${item.countToday}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


// ── Log tile ──────────────────────────────────────────────────────────────────

class _FaceLogTile extends StatelessWidget {
  final FaceLog log;

  const _FaceLogTile({required this.log});

  @override
  Widget build(BuildContext context) {
    final theme    = Theme.of(context);
    final initials =
        log.name.trim().isEmpty ? '?' : log.name.trim()[0].toUpperCase();

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: log.isPatient
            ? theme.colorScheme.errorContainer
            : theme.colorScheme.primaryContainer,
        child: Text(
          initials,
          style: theme.textTheme.titleMedium?.copyWith(
            color: log.isPatient
                ? theme.colorScheme.onErrorContainer
                : theme.colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              log.name,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (log.isPatient) ...[
            const SizedBox(width: 6),
            _PatientBadge(),
          ],
        ],
      ),
      subtitle: Text(
        log.datetimeVn.isNotEmpty
            ? log.datetimeVn
            : _formatDt(log.recognizedAt),
        style: theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      trailing: log.confidence != null
          ? Text(
              '${(log.confidence! * 100).toStringAsFixed(0)}%',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : null,
    );
  }

  String _formatDt(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$h:$m $d/$mo/${dt.year}';
  }
}


class _PatientBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Bệnh nhân',
        style: theme.textTheme.labelSmall
            ?.copyWith(color: theme.colorScheme.onErrorContainer),
      ),
    );
  }
}


// ── Error view ────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded,
                size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(error,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
