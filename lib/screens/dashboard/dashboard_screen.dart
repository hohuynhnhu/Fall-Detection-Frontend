import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/live_status_provider.dart';
import '../../providers/fall_event_provider.dart';
import 'widgets/connection_badge.dart';
import 'widgets/live_status_card.dart';
import 'widgets/recent_falls_list.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FallEventProvider>().loadEvents();
    });
  }

  Future<void> _refresh() async {
    await Future.wait([
      context.read<LiveStatusProvider>().loadLiveStates(),
      context.read<FallEventProvider>().loadEvents(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Monitor'),
        centerTitle: false,
        actions: const [
          ConnectionBadge(),
          SizedBox(width: 16),
        ],
      ),
      body: Consumer<LiveStatusProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.cameraStates.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null && provider.cameraStates.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off_rounded,
                      size: 64, color: theme.colorScheme.error),
                  const SizedBox(height: 16),
                  Text(
                    'Cannot connect to server',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    provider.error!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (provider.cameraStates.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                  const Center(
                    child: Column(
                      children: [
                        Icon(Icons.videocam_off_rounded, size: 64),
                        SizedBox(height: 12),
                        Text('No cameras connected'),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 300,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.1,
                    ),
                    itemCount: provider.cameraStates.length,
                    itemBuilder: (context, i) => LiveStatusCard(
                      cameraState: provider.cameraStates[i],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: RecentFallsList()),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              ],
            ),
          );
        },
      ),
    );
  }
}
