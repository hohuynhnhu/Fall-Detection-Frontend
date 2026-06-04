import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/fall_event.dart';
import '../../providers/fall_event_provider.dart';
import '../../providers/patient_pose_provider.dart';
import 'widgets/fall_event_tile.dart';
import 'widgets/filter_bar.dart';
import 'widgets/patient_pose_tile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DateFilter _filter = DateFilter.all;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FallEventProvider>().loadEvents();
      context.read<PatientPoseProvider>().loadRecords();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch sử'),
        centerTitle: false,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Té ngã'),
            Tab(text: 'Tư thế bệnh nhân'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _FallHistoryTab(filter: _filter, onFilterChanged: (f) => setState(() => _filter = f)),
          const _PatientPoseTab(),
        ],
      ),
    );
  }
}

class _FallHistoryTab extends StatelessWidget {
  final DateFilter filter;
  final ValueChanged<DateFilter> onFilterChanged;

  const _FallHistoryTab({required this.filter, required this.onFilterChanged});

  List<FallEvent> _applyFilter(List<FallEvent> events) {
    final now = DateTime.now();
    return switch (filter) {
      DateFilter.today => events
          .where((e) =>
              e.timestamp.year == now.year &&
              e.timestamp.month == now.month &&
              e.timestamp.day == now.day)
          .toList(),
      DateFilter.week => events
          .where((e) =>
              e.timestamp.isAfter(now.subtract(const Duration(days: 7))))
          .toList(),
      DateFilter.all => events,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FallEventProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && provider.events.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.error != null && provider.events.isEmpty) {
          return _ErrorView(
            message: provider.error!,
            onRetry: () => context.read<FallEventProvider>().loadEvents(),
          );
        }

        final filtered = _applyFilter(provider.events.toList());

        return Column(
          children: [
            FilterBar(selected: filter, onChanged: onFilterChanged),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => context.read<FallEventProvider>().loadEvents(),
                child: filtered.isEmpty
                    ? _EmptyView(message: 'Chưa có sự kiện té ngã nào')
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _i) => const Divider(height: 1),
                        itemBuilder: (context, i) =>
                            FallEventTile(event: filtered[i]),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PatientPoseTab extends StatelessWidget {
  const _PatientPoseTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<PatientPoseProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading && provider.records.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.error != null && provider.records.isEmpty) {
          return _ErrorView(
            message: provider.error!,
            onRetry: () => context.read<PatientPoseProvider>().loadRecords(),
          );
        }

        return RefreshIndicator(
          onRefresh: () => context.read<PatientPoseProvider>().loadRecords(),
          child: provider.records.isEmpty
              ? _EmptyView(message: 'Chưa có dữ liệu tư thế')
              : ListView.separated(
                  itemCount: provider.records.length,
                  separatorBuilder: (_, _i) => const Divider(height: 1),
                  itemBuilder: (context, i) =>
                      PatientPoseTile(record: provider.records[i]),
                ),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded,
                size: 56, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium),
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

class _EmptyView extends StatelessWidget {
  final String message;

  const _EmptyView({required this.message});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
        Center(
          child: Column(
            children: [
              Icon(Icons.check_circle_outline,
                  size: 64,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              const SizedBox(height: 12),
              Text(message, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ],
    );
  }
}
