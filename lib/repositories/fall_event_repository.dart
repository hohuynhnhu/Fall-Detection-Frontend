import '../models/fall_event.dart';
import '../models/patient_pose_record.dart';
import '../models/pose_state.dart';
import '../services/api_service.dart';

class FallEventRepository {
  final ApiService _api;

  const FallEventRepository(this._api);

  Future<FallEvent?> getFallById(String id) async {
    try {
      final res = await _api.get('/events/falls/$id');
      if (res is Map<String, dynamic>) return FallEvent.fromJson(res);
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<FallEvent>> getFalls({int page = 1, int pageSize = 20}) async {
    final res = await _api.get(
      '/events/falls?camera_id=cam_0&page=$page&page_size=$pageSize',
    );
    // Backend có thể trả List hoặc paginated {items: [...]}
    final List<dynamic> raw;
    if (res is List) {
      raw = res;
    } else if (res is Map && res['items'] is List) {
      raw = res['items'] as List<dynamic>;
    } else {
      raw = [];
    }
    final events = raw
        .cast<Map<String, dynamic>>()
        .map(FallEvent.fromJson)
        .toList();
    events.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return events;
  }

  Future<List<PoseState>> getLiveStates() async {
    final data =
        await _api.get('/events/live?camera_id=cam_0') as List<dynamic>;
    return data
        .cast<Map<String, dynamic>>()
        .map(PoseState.fromJson)
        .toList();
  }

  Future<List<PatientPoseRecord>> getPatientPoses({
    int page = 1,
    int pageSize = 20,
    String? personId,
    String? dateFrom,
    String? dateTo,
  }) async {
    final params = StringBuffer(
      '/events/patient-poses?page=$page&page_size=$pageSize',
    );
    if (personId != null) params.write('&person_id=$personId');
    if (dateFrom != null) params.write('&date_from=$dateFrom');
    if (dateTo != null) params.write('&date_to=$dateTo');

    final res = await _api.get(params.toString());
    final List<dynamic> raw;
    if (res is List) {
      raw = res;
    } else if (res is Map && res['items'] is List) {
      raw = res['items'] as List<dynamic>;
    } else {
      raw = [];
    }
    return raw
        .cast<Map<String, dynamic>>()
        .map(PatientPoseRecord.fromJson)
        .toList();
  }
}
