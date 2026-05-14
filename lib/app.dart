import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/router.dart';
import 'models/pose_event.dart';
import 'providers/auth_provider.dart';
import 'providers/live_status_provider.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final GoRouter _router;
  StreamSubscription<PoseEvent>? _alertSub;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final authProvider = context.read<AuthProvider>();
      final liveProvider = context.read<LiveStatusProvider>();

      _router = createRouter(authProvider: authProvider);

      _alertSub = liveProvider.fallAlertStream.listen((event) {
        if (authProvider.isAuthenticated) {
          _router.push('/alert', extra: event);
        }
      });
    }
  }

  @override
  void dispose() {
    _alertSub?.cancel();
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
