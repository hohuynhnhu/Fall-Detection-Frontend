import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/fall_event.dart';
import '../../providers/fall_event_provider.dart';
import 'widgets/fall_event_tile.dart';
import 'widgets/filter_bar.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateFilter _filter = DateFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FallEventProvider>().loadEvents();
    });
  }

  List<FallEvent> _applyFilter(List<FallEvent> events) {
    final now = DateTime.now();
    return switch (_filter) {
      DateFilter.today => events
          .where((e) =>
              e.timestamp.year == now.year &&
              e.timestamp.month == now.month &&
              e.timestamp.day == now.day)
          .toList(),
      DateFilter.week => events
          .where((e) => e.timestamp.isAfter(now.subtract(const Duration(days: 7))))
          .toList(),
      DateFilter.all => events,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fall History'),
        centerTitle: false,
      ),
      body: Consumer<FallEventProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.events.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final filtered = _applyFilter(provider.events.toList());

          return Column(
            children: [
              FilterBar(
                selected: _filter,
                onChanged: (f) => setState(() => _filter = f),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => context.read<FallEventProvider>().loadEvents(),
                  child: filtered.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                            Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: 64,
                                    color:
                                        Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No falls recorded',
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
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
      ),
    );
  }
}
