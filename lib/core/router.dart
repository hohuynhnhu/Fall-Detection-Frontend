import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/pose_event.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../screens/alert/fall_alert_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/contacts/contacts_screen.dart';
import '../screens/history/history_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/family/face_log_screen.dart';
import '../screens/family/family_list_screen.dart';
import '../screens/family/family_register_screen.dart';
import '../screens/settings/profile_screen.dart';
import '../screens/settings/settings_screen.dart';

GoRouter createRouter({
  required AuthProvider authProvider,
  String? fcmToken,
}) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final isAuth = authProvider.isAuthenticated;
      final loc = state.matchedLocation;
      final isAuthRoute = loc == '/login' ||
          loc == '/register' ||
          loc == '/forgot-password';

      if (!isAuth && !isAuthRoute) return '/login';
      if (isAuth && isAuthRoute) return '/';
      return null;
    },
    routes: [
      // ── Auth routes ──────────────────────────────────────────────────────
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),

      // ── Main shell (bottom nav) ──────────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => _MainShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (_, _s) =>
                const NoTransitionPage(child: NotificationsScreen()),
          ),
          GoRoute(
            path: '/history',
            pageBuilder: (_, _s) =>
                const NoTransitionPage(child: HistoryScreen()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, _s) => NoTransitionPage(
              child: SettingsScreen(fcmToken: fcmToken),
            ),
            routes: [
              GoRoute(
                path: 'contacts',
                builder: (_, __) => const ContactsScreen(),
              ),
              GoRoute(
                path: 'reports',
                builder: (_, __) => const ReportsScreen(),
              ),
              GoRoute(
                path: 'profile',
                builder: (_, __) => const ProfileScreen(),
              ),
              GoRoute(
                path: 'family',
                builder: (_, __) => const FamilyListScreen(),
                routes: [
                  GoRoute(
                    path: 'register',
                    builder: (_, __) => const FamilyRegisterScreen(),
                  ),
                  GoRoute(
                    path: 'face-logs',
                    builder: (_, __) => const FaceLogScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // ── Modal ────────────────────────────────────────────────────────────
      GoRoute(
        path: '/alert',
        builder: (context, state) =>
            FallAlertScreen(event: state.extra as PoseEvent),
      ),
    ],
  );
}

class _MainShell extends StatelessWidget {
  final Widget child;
  const _MainShell({required this.child});

  static int _locationToIndex(String location) {
    if (location.startsWith('/history')) return 1;
    if (location.startsWith('/settings')) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final currentIndex = _locationToIndex(location);
    final unread = context.watch<NotificationProvider>().unreadCount;

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              context.go('/');
            case 1:
              context.go('/history');
            case 2:
              context.go('/settings');
          }
        },
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications),
            ),
            label: 'Thông báo',
          ),
          const NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Lịch sử',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Cài đặt',
          ),
        ],
      ),
    );
  }
}
