class PoseState {
  final String cameraId;
  final String? cameraName;
  final String state;
  final DateTime lastUpdate;
  final String? snapshotUrl;

  const PoseState({
    required this.cameraId,
    this.cameraName,
    required this.state,
    required this.lastUpdate,
    this.snapshotUrl,
  });

  factory PoseState.fromJson(Map<String, dynamic> json) => PoseState(
        cameraId: json['camera_id'] as String,
        cameraName: json['camera_name'] as String?,
        state: json['state'] as String? ?? 'normal',
        lastUpdate: DateTime.parse(
          (json['last_update'] ?? json['timestamp']) as String,
        ),
        snapshotUrl: json['snapshot_url'] as String?,
      );

  PoseState copyWith({
    String? state,
    DateTime? lastUpdate,
    String? snapshotUrl,
  }) =>
      PoseState(
        cameraId: cameraId,
        cameraName: cameraName,
        state: state ?? this.state,
        lastUpdate: lastUpdate ?? this.lastUpdate,
        snapshotUrl: snapshotUrl ?? this.snapshotUrl,
      );
}
