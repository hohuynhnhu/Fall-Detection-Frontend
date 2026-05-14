import '../models/feature_config.dart';
import '../services/api_service.dart';

class FeatureRepository {
  final ApiService _api;

  const FeatureRepository(this._api);

  String _path(String? cameraId) {
    if (cameraId == null || cameraId.isEmpty) return '/config/features';
    return '/config/features?camera_id=$cameraId';
  }

  Future<FeatureConfig> getFeatures({String? cameraId}) async {
    final data = await _api.get(_path(cameraId)) as Map<String, dynamic>;
    return FeatureConfig.fromJson(data);
  }

  Future<FeatureConfig> updateFeatures(
    FeatureConfig config, {
    String? cameraId,
  }) async {
    final data = await _api.patch(_path(cameraId), config.toJson())
        as Map<String, dynamic>;
    final payload = data['features'] as Map<String, dynamic>? ?? data;
    return FeatureConfig.fromJson(payload);
  }
}
