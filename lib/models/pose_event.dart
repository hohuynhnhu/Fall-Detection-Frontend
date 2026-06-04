class PoseEvent {
  final String type;
  final String cameraId;
  final DateTime timestamp;
  final String? state;
  final String? snapshotUrl;
  final String? clipUrl;
  final int? personCount;
  final double? confidence;
  final int? frameId;
  final double? velocity;
  final String? personId;
  final String? personName;
  final String? prevState;

  const PoseEvent({
    required this.type,
    required this.cameraId,
    required this.timestamp,
    this.state,
    this.snapshotUrl,
    this.clipUrl,
    this.personCount,
    this.confidence,
    this.frameId,
    this.velocity,
    this.personId,
    this.personName,
    this.prevState,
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
      clipUrl: json['clip_url'] as String?,
      personCount: json['person_count'] as int?,
      confidence: (json['confidence'] as num?)?.toDouble(),
      frameId: json['frame_id'] as int?,
      velocity: (json['velocity'] as num?)?.toDouble(),
      personId: json['person_id'] as String?,
      personName: json['person_name'] as String?,
      prevState: json['prev_state'] as String?,
    );
  }
}
