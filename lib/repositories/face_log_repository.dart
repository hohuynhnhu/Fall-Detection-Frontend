import '../models/face_log.dart';
import '../services/api_service.dart';

class FaceLogRepository {
  final ApiService _api;

  const FaceLogRepository(this._api);

  Future<({List<FaceLog> items, int total, int totalPages})> getLogs({
    int page = 1,
    int limit = 20,
    String? personId,
    double? dateFrom,
    double? dateTo,
  }) async {
    final params = StringBuffer('/face-logs?page=$page&limit=$limit');
    if (personId != null) params.write('&person_id=$personId');
    if (dateFrom != null) params.write('&date_from=$dateFrom');
    if (dateTo   != null) params.write('&date_to=$dateTo');

    final res = await _api.get(params.toString());
    final map = res as Map<String, dynamic>;

    final items = (map['items'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(FaceLog.fromJson)
        .toList();

    return (
      items:      items,
      total:      (map['total']       as int?) ?? 0,
      totalPages: (map['total_pages'] as int?) ?? 1,
    );
  }

  Future<FaceLogSummary> getSummary() async {
    final res = await _api.get('/face-logs/summary');
    return FaceLogSummary.fromJson(res as Map<String, dynamic>);
  }
}
