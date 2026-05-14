import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/constants.dart';
import 'providers/auth_provider.dart';
import 'providers/fall_event_provider.dart';
import 'providers/live_status_provider.dart';
import 'providers/threshold_provider.dart';
import 'providers/feature_provider.dart';
import 'repositories/app_settings_repository.dart';
import 'repositories/feature_repository.dart';
import 'repositories/auth_repository.dart';
import 'providers/family_member_provider.dart';
import 'repositories/fall_event_repository.dart';
import 'repositories/family_member_repository.dart';
import 'repositories/threshold_repository.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/websocket_service.dart';
import 'firebase_options.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase — cần google-services.json trong android/app/
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Shared dependencies
  final prefs = await SharedPreferences.getInstance();
  final dio = Dio(BaseOptions(
    baseUrl: AppConstants.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {'Content-Type': 'application/json'},
  ));

  // Auth
  final authService = AuthService();
  final authRepo = AuthRepository(authService, prefs, dio);
  final authProvider = AuthProvider(authRepo);
  authProvider.init(); // restore session từ SharedPreferences

  // Other services
  final apiService = ApiService();
  final wsService = WebSocketService();
  final notifService = NotificationService();
  await notifService.initialize();

  final fallEventRepo = FallEventRepository(apiService);
  final thresholdRepo = ThresholdRepository(apiService);
  final featureRepo = FeatureRepository(apiService);
  final appSettingsRepo = AppSettingsRepository(apiService);
  final familyMemberRepo = FamilyMemberRepository(apiService);

  final liveProvider = LiveStatusProvider(wsService, fallEventRepo);
  final fallEventProvider = FallEventProvider(fallEventRepo);
  final thresholdProvider = ThresholdProvider(thresholdRepo);
  final featureProvider = FeatureProvider(featureRepo);
  final familyMemberProvider = FamilyMemberProvider(familyMemberRepo);

  await liveProvider.initialize();

  if (notifService.fcmToken != null) {
    try {
      await appSettingsRepo.registerDevice(notifService.fcmToken!);
    } catch (_) {}
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: liveProvider),
        ChangeNotifierProvider.value(value: fallEventProvider),
        ChangeNotifierProvider.value(value: thresholdProvider),
        ChangeNotifierProvider.value(value: featureProvider),
        ChangeNotifierProvider.value(value: familyMemberProvider),
        Provider.value(value: notifService),
      ],
      child: const App(),
    ),
  );
}
