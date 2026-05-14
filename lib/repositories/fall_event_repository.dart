import '../models/fall_event.dart';
import '../models/pose_state.dart';
import '../services/api_service.dart';

class FallEventRepository {
  final ApiService _api;

  const FallEventRepository(this._api);

  Future<List<FallEvent>> getFalls() async {
    final data = await _api.get('/events/falls') as List<dynamic>;
    return data
        .cast<Map<String, dynamic>>()
        .map(FallEvent.fromJson)
        .toList();
  }

  Future<List<PoseState>> getLiveStates() async {
    final data = await _api.get('/events/live') as List<dynamic>;
    return data
        .cast<Map<String, dynamic>>()
        .map(PoseState.fromJson)
        .toList();
  }
}
