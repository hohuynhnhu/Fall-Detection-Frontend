import '../services/api_service.dart';

class AppSettingsRepository {
  final ApiService _api;

  const AppSettingsRepository(this._api);

  Future<void> registerDevice(String fcmToken) async {
    await _api.post('/devices/register', {
      'token': fcmToken,
      'platform': 'android',
    });
  }

  Future<void> unregisterDevice(String fcmToken) async {
    await _api.delete('/devices/unregister', {'token': fcmToken});
  }
}
