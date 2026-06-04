class FallEvent {
  final String id;
  final String cameraId;
  final String? cameraName;
  final DateTime timestamp;
  final String? snapshotUrl;
  final String severity;
  final String? clipUrl;
  final String? datetimeVn;
  final double? velocity;

  const FallEvent({
    required this.id,
    required this.cameraId,
    this.cameraName,
    required this.timestamp,
    this.snapshotUrl,
    required this.severity,
    this.clipUrl,
    this.datetimeVn,
    this.velocity,
  });

  factory FallEvent.fromJson(Map<String, dynamic> json) => FallEvent(
        id: json['id']?.toString() ?? '',
        cameraId: json['camera_id']?.toString() ?? '',
        cameraName: json['camera_name'] as String?,
        timestamp: _parseTs(json['timestamp']),
        snapshotUrl: json['snapshot_url'] as String?,
        severity: json['severity'] as String? ?? 'medium',
        clipUrl: json['clip_url'] as String?,
        datetimeVn: json['datetime_vn'] as String?,
        velocity: (json['velocity'] as num?)?.toDouble(),
      );

  static DateTime _parseTs(dynamic ts) {
    if (ts == null) return DateTime.now();
    if (ts is num) return DateTime.fromMillisecondsSinceEpoch((ts * 1000).round());
    return DateTime.parse(ts as String);
  }
}
