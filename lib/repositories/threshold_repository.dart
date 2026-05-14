import '../models/threshold_config.dart';
import '../services/api_service.dart';

class ThresholdRepository {
  final ApiService _api;

  const ThresholdRepository(this._api);

  String _path(String? cameraId) {
    if (cameraId == null || cameraId.isEmpty) return '/config/thresholds';
    return '/config/thresholds?camera_id=$cameraId';
  }

  Future<ThresholdConfig> getThresholds({String? cameraId}) async {
    final data = await _api.get(_path(cameraId)) as Map<String, dynamic>;
    return ThresholdConfig.fromJson(data);
  }

  Future<ThresholdConfig> updateThresholds(
    ThresholdConfig config, {
    String? cameraId,
  }) async {
    final data = await _api.patch(_path(cameraId), config.toJson())
        as Map<String, dynamic>;
    final payload = data['thresholds'] as Map<String, dynamic>? ?? data;
    return ThresholdConfig.fromJson(payload);
  }

  Future<void> resetThresholds({String? cameraId}) async {
    final path = cameraId == null || cameraId.isEmpty
        ? '/config/thresholds/reset'
        : '/config/thresholds/reset?camera_id=$cameraId';
    await _api.post(path, {});
  }
}
