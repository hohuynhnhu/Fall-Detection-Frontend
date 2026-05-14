class PoseEvent {
  final String type;
  final String cameraId;
  final DateTime timestamp;
  final String? state;
  final String? snapshotUrl;
  final int? personCount;
  final double? confidence;
  final int? frameId;

  const PoseEvent({
    required this.type,
    required this.cameraId,
    required this.timestamp,
    this.state,
    this.snapshotUrl,
    this.personCount,
    this.confidence,
    this.frameId,
  });

  factory PoseEvent.fromJson(Map<String, dynamic> json) {
    final ts = json['timestamp'];
    final timestamp = ts is num
        ? DateTime.fromMillisecondsSinceEpoch((ts * 1000).round())
        : DateTime.parse(ts as String);

    return PoseEvent(
      type: json['type'] as String,
      cameraId: json['camera_id'] as String,
      timestamp: timestamp,
      state: json['state'] as String?,
      snapshotUrl: json['snapshot_url'] as String?,
      personCount: json['person_count'] as int?,
      confidence: (json['confidence'] as num?)?.toDouble(),
      frameId: json['frame_id'] as int?,
    );
  }
}
