import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/patient_pose_record.dart';

class PatientPoseTile extends StatelessWidget {
  final PatientPoseRecord record;

  const PatientPoseTile({super.key, required this.record});

  String get _displayTime =>
      record.datetimeVn.isNotEmpty
          ? record.datetimeVn
          : DateFormat('HH:mm dd/MM/yyyy').format(record.timestamp.toLocal());

  static String _stateLabel(String state) => switch (state.toUpperCase()) {
        'LYING'    => 'Nằm',
        'SITTING'  => 'Ngồi',
        'STANDING' => 'Đứng',
        'WALKING'  => 'Đi bộ',
        'FALLING'  => 'Đang ngã',
        _          => state,
      };

  static Color _stateColor(String state) => switch (state.toUpperCase()) {
        'LYING'    => Colors.orange,
        'FALLING'  => Colors.red,
        'WALKING'  => Colors.green,
        _          => Colors.blue,
      };

  @override
  Widget build(BuildContext context) {
    final color = _stateColor(record.state);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(Icons.accessibility_new_rounded, color: color),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              record.personName.isNotEmpty ? record.personName : 'Không rõ',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _stateLabel(record.state),
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _displayTime,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (record.prevState != null)
            Text(
              'Trước: ${_stateLabel(record.prevState!)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
        ],
      ),
      isThreeLine: record.prevState != null,
    );
  }
}
