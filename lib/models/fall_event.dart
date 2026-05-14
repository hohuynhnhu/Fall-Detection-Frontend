class FallEvent {
  final String id;
  final String cameraId;
  final String? cameraName;
  final DateTime timestamp;
  final String? snapshotUrl;
  final String severity;

  const FallEvent({
    required this.id,
    required this.cameraId,
    this.cameraName,
    required this.timestamp,
    this.snapshotUrl,
    required this.severity,
  });

  factory FallEvent.fromJson(Map<String, dynamic> json) => FallEvent(
        id: json['id'] as String,
        cameraId: json['camera_id'] as String,
        cameraName: json['camera_name'] as String?,
        timestamp: DateTime.parse(json['timestamp'] as String),
        snapshotUrl: json['snapshot_url'] as String?,
        severity: json['severity'] as String? ?? 'medium',
      );
}
