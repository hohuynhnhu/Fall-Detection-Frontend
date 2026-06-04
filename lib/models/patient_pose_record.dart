class PatientPoseRecord {
  final int id;
  final String cameraId;
  final DateTime timestamp;
  final String state;
  final String? prevState;
  final String personId;
  final String personName;
  final int? frameId;
  final String datetimeVn;

  const PatientPoseRecord({
    required this.id,
    required this.cameraId,
    required this.timestamp,
    required this.state,
    this.prevState,
    required this.personId,
    required this.personName,
    this.frameId,
    required this.datetimeVn,
  });

  factory PatientPoseRecord.fromJson(Map<String, dynamic> json) {
    final ts = json['timestamp'];
    final timestamp = ts is num
        ? DateTime.fromMillisecondsSinceEpoch((ts * 1000).round())
        : DateTime.parse(ts as String);

    return PatientPoseRecord(
      id: json['id'] as int,
      cameraId: json['camera_id'] as String,
      timestamp: timestamp,
      state: json['state'] as String? ?? '',
      prevState: json['prev_state'] as String?,
      personId: json['person_id'] as String? ?? '',
      personName: json['person_name'] as String? ?? '',
      frameId: json['frame_id'] as int?,
      datetimeVn: json['datetime_vn'] as String? ?? '',
    );
  }
}
