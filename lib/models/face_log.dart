class FaceLog {
  final int id;
  final String personId;
  final String name;
  final bool isPatient;
  final double? confidence;
  final String cameraId;
  final DateTime recognizedAt;
  final String datetimeVn;

  const FaceLog({
    required this.id,
    required this.personId,
    required this.name,
    required this.isPatient,
    this.confidence,
    required this.cameraId,
    required this.recognizedAt,
    required this.datetimeVn,
  });

  factory FaceLog.fromJson(Map<String, dynamic> json) => FaceLog(
        id:           json['id'] as int,
        personId:     json['person_id'] as String,
        name:         json['name'] as String,
        isPatient:    json['is_patient'] as bool? ?? false,
        confidence:   (json['confidence'] as num?)?.toDouble(),
        cameraId:     json['camera_id'] as String? ?? '',
        recognizedAt: _parseTs(json['recognized_at']),
        datetimeVn:   json['datetime_vn'] as String? ?? '',
      );

  static DateTime _parseTs(dynamic ts) {
    if (ts == null) return DateTime.now();
    if (ts is num) {
      return DateTime.fromMillisecondsSinceEpoch((ts * 1000).round());
    }
    return DateTime.parse(ts as String);
  }
}


class FaceLogSummaryItem {
  final String personId;
  final String name;
  final bool isPatient;
  final int countToday;

  const FaceLogSummaryItem({
    required this.personId,
    required this.name,
    required this.isPatient,
    required this.countToday,
  });

  factory FaceLogSummaryItem.fromJson(Map<String, dynamic> json) =>
      FaceLogSummaryItem(
        personId:   json['person_id'] as String,
        name:       json['name'] as String,
        isPatient:  json['is_patient'] as bool? ?? false,
        countToday: json['count_today'] as int? ?? 0,
      );
}


class FaceLogSummary {
  final String date;
  final List<FaceLogSummaryItem> members;

  const FaceLogSummary({required this.date, required this.members});

  factory FaceLogSummary.fromJson(Map<String, dynamic> json) => FaceLogSummary(
        date:    json['date'] as String? ?? '',
        members: (json['members'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>()
            .map(FaceLogSummaryItem.fromJson)
            .toList(),
      );
}
