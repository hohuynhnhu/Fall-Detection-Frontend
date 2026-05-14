import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/constants.dart';
import '../../../models/fall_event.dart';

class FallEventTile extends StatelessWidget {
  final FallEvent event;

  const FallEventTile({super.key, required this.event});

  Color get _severityColor {
    switch (event.severity.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  void _showDetail(BuildContext context) {
    final imageUrl = AppConstants.imageUrl(event.snapshotUrl);
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  height: 220,
                  errorWidget: (_, _e, _s) => const SizedBox(height: 8),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.cameraName ?? event.cameraId,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd/MM/yyyy HH:mm:ss')
                        .format(event.timestamp.toLocal()),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  _SeverityChip(severity: event.severity, color: _severityColor),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => _showDetail(context),
      leading: CircleAvatar(
        backgroundColor: _severityColor.withValues(alpha: 0.12),
        child: Icon(Icons.warning_rounded, color: _severityColor),
      ),
      title: Text(
        event.cameraName ?? event.cameraId,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        DateFormat('dd/MM/yyyy HH:mm').format(event.timestamp.toLocal()),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: _SeverityChip(severity: event.severity, color: _severityColor),
    );
  }
}

class _SeverityChip extends StatelessWidget {
  final String severity;
  final Color color;
  const _SeverityChip({required this.severity, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        severity.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
