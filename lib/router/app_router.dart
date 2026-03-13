import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/medicine.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/health_assessment_screen.dart';
import '../screens/ml_result_screen.dart';
import '../screens/main_shell_screen.dart';
import '../screens/medicine/add_medicine_screen.dart';
import '../screens/reminders_screen.dart';
import '../screens/history_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/daily_health_screen.dart';
import '../admin/admin_login_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_users_screen.dart';

class AppRouter {
  static final _rootNavigatorKey = GlobalKey<NavigatorState>();

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/assessment', builder: (_, __) => const HealthAssessmentScreen()),
      GoRoute(path: '/ml-result', builder: (_, __) => const MLResultScreen()),
      GoRoute(path: '/dashboard', builder: (_, __) => const MainShellScreen()),
      GoRoute(path: '/add-medicine', builder: (_, __) => const AddMedicineScreen()),
      GoRoute(
        path: '/medicine/edit',
        builder: (_, state) => AddMedicineScreen(initialMedicine: state.extra as Medicine?),
      ),
      GoRoute(path: '/reminders', builder: (_, __) => const RemindersScreen()),
      GoRoute(path: '/history', builder: (_, __) => const HistoryScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/daily-health', builder: (_, __) => const DailyHealthScreen()),
      GoRoute(path: '/admin/login', builder: (_, __) => const AdminLoginScreen()),
      GoRoute(path: '/admin/dashboard', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(path: '/admin/users', builder: (_, __) => const AdminUsersScreen()),
    ],
  );
}
