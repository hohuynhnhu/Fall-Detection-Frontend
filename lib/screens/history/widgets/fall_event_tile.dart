import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/fall_event.dart';
import '../../shared/video_player_sheet.dart';

class FallEventTile extends StatelessWidget {
  final FallEvent event;

  const FallEventTile({super.key, required this.event});

  String get _displayTime =>
      event.datetimeVn ??
      DateFormat('HH:mm dd/MM/yyyy').format(event.timestamp.toLocal());

  void _openVideo(BuildContext context) {
    VideoPlayerSheet.show(
      context,
      clipUrl: event.clipUrl!,
      cameraLabel: event.cameraName ?? event.cameraId,
      datetimeVn: event.datetimeVn,
      velocity: event.velocity,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasClip = event.clipUrl != null && event.clipUrl!.isNotEmpty;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: Colors.red.withValues(alpha: 0.12),
        child: const Icon(Icons.warning_rounded, color: Colors.red),
      ),
      title: Text(
        _displayTime,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            event.cameraName ?? event.cameraId,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (event.velocity != null)
            Text(
              'Tốc độ: ${event.velocity!.toStringAsFixed(1)} px/s',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
        ],
      ),
      trailing: hasClip
          ? IconButton(
              icon: const Icon(Icons.play_circle, color: Colors.red, size: 36),
              tooltip: 'Xem video',
              onPressed: () => _openVideo(context),
            )
          : null,
      isThreeLine: event.velocity != null,
    );
  }
}
