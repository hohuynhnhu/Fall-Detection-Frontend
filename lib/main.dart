import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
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
import 'providers/contact_provider.dart';
import 'providers/family_member_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/face_log_provider.dart';
import 'providers/patient_pose_provider.dart';
import 'providers/report_provider.dart';
import 'repositories/contact_repository.dart';
import 'repositories/face_log_repository.dart';
import 'repositories/fall_event_repository.dart';
import 'repositories/family_member_repository.dart';
import 'repositories/report_repository.dart';
import 'repositories/threshold_repository.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/cloudinary_service.dart';
import 'services/notification_service.dart';
import 'services/notification_storage_service.dart';
import 'services/websocket_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final prefs = await SharedPreferences.getInstance();
  final authService = AuthService();

  final dio = Dio(BaseOptions(
    baseUrl: AppConstants.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {'Content-Type': 'application/json'},
  ));

  // Attach Firebase ID token to every request automatically
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      try {
        final token = await authService.getIdToken();
        options.headers['Authorization'] = 'Bearer $token';
      } catch (_) {
        // Not yet authenticated — proceed without token
      }
      handler.next(options);
    },
  ));

  final authRepo = AuthRepository(authService, prefs, dio);
  final authProvider = AuthProvider(authRepo);
  authProvider.init();

  final cloudinaryService = CloudinaryService(
    cloudName: dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? '',
    apiKey: dotenv.env['CLOUDINARY_API_KEY'] ?? '',
    apiSecret: dotenv.env['CLOUDINARY_API_SECRET'] ?? '',
  );

  final apiService = ApiService(dio);
  final wsService = WebSocketService();
  final notifService = NotificationService();
  await notifService.initialize();

  final notificationStorage = NotificationStorageService(prefs);
  final notificationProvider = NotificationProvider(notificationStorage);

  // Khi FCM nhận foreground notification → lưu vào provider
  notifService.onNotification = (n) => notificationProvider.add(n);

  final faceLogRepo = FaceLogRepository(apiService);
  final fallEventRepo = FallEventRepository(apiService);
  final thresholdRepo = ThresholdRepository(apiService);
  final featureRepo = FeatureRepository(apiService);
  final appSettingsRepo = AppSettingsRepository(apiService);
  final familyMemberRepo = FamilyMemberRepository(apiService);
  final contactRepo = ContactRepository(dio);
  final reportRepo = ReportRepository(dio);

  final faceLogProvider = FaceLogProvider(faceLogRepo);
  final liveProvider = LiveStatusProvider(wsService, fallEventRepo);
  final fallEventProvider = FallEventProvider(fallEventRepo);
  final patientPoseProvider = PatientPoseProvider(fallEventRepo);
  final thresholdProvider = ThresholdProvider(thresholdRepo);
  final featureProvider = FeatureProvider(featureRepo);
  final familyMemberProvider = FamilyMemberProvider(familyMemberRepo);
  final contactProvider = ContactProvider(contactRepo);
  final reportProvider = ReportProvider(reportRepo);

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
        ChangeNotifierProvider.value(value: contactProvider),
        ChangeNotifierProvider.value(value: reportProvider),
        ChangeNotifierProvider.value(value: notificationProvider),
        ChangeNotifierProvider.value(value: faceLogProvider),
        ChangeNotifierProvider.value(value: patientPoseProvider),
        Provider.value(value: notifService),
        Provider.value(value: cloudinaryService),
        Provider.value(value: fallEventRepo),
      ],
      child: const App(),
    ),
  );
}
