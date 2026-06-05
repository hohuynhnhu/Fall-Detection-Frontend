import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/router.dart';
import 'models/app_notification.dart';
import 'models/patient_pose_record.dart';
import 'models/pose_event.dart';
import 'providers/auth_provider.dart';
import 'providers/live_status_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/patient_pose_provider.dart';
import 'repositories/fall_event_repository.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  late final GoRouter _router;
  StreamSubscription<PoseEvent>? _alertSub;
  StreamSubscription<PatientPoseRecord>? _poseSub;
  bool _initialized = false;

  NotificationProvider? _notifProvider;
  FallEventRepository? _fallEventRepo;
  AuthProvider? _authProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncNotifications();
    }
  }

  void _syncNotifications() {
    final notif = _notifProvider;
    final repo = _fallEventRepo;
    final auth = _authProvider;
    if (notif != null && repo != null && auth != null && auth.isAuthenticated) {
      notif.syncFromApi(repo);
    }
  }

  void _onAuthChanged() {
    if (_authProvider?.isAuthenticated == true) {
      _syncNotifications();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final authProvider = context.read<AuthProvider>();
      final liveProvider = context.read<LiveStatusProvider>();

      _router = createRouter(authProvider: authProvider);

      final notifProvider = context.read<NotificationProvider>();
      final fallEventRepo = context.read<FallEventRepository>();

      _notifProvider = notifProvider;
      _fallEventRepo = fallEventRepo;
      _authProvider = authProvider;

      authProvider.addListener(_onAuthChanged);

      // Sync ngay nếu đã đăng nhập
      if (authProvider.isAuthenticated) {
        WidgetsBinding.instance.addPostFrameCallback(
            (_) => notifProvider.syncFromApi(fallEventRepo));
      }

      _alertSub = liveProvider.fallAlertStream.listen((event) {
        if (authProvider.isAuthenticated) {
          _router.push('/alert', extra: event);
          // notifProvider.add(AppNotification(
          //   id: 'ws_${event.timestamp.millisecondsSinceEpoch}',
          //   type: 'fall_alert',
          //   title: 'Phát hiện té ngã',
          //   body: 'Camera ${event.cameraId}',
          //   receivedAt: event.timestamp,
          // ));
        }
      });

      final patientPoseProvider = context.read<PatientPoseProvider>();
      _poseSub = liveProvider.patientPoseStream.listen((record) {
        patientPoseProvider.addFromWs(record);
        if (authProvider.isAuthenticated) {
          notifProvider.add(AppNotification(
            id: 'pose_${record.id}',
            type: 'pose_alert',
            title: 'Thay đổi tư thế',
            body: record.prevState != null
                ? '${record.personName}: ${poseStateLabel(record.prevState!)} → ${poseStateLabel(record.state)}'
                : '${record.personName}: ${poseStateLabel(record.state)}',
            receivedAt: record.timestamp,
          ));
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authProvider?.removeListener(_onAuthChanged);
    _alertSub?.cancel();
    _poseSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Fall Detection',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.light,
        ),
      ),
      routerConfig: _router,
    );
  }
}
