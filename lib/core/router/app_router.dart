import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/login_screen.dart';
import '../../features/director/director_main_scaffold.dart';
import '../../features/student/student_main_scaffold.dart';
import '../../features/teacher/teacher_main_scaffold.dart';
import '../theme/app_theme.dart';
import '../../providers/auth_provider.dart';

GoRouter createRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: authProvider,
    redirect: (BuildContext context, GoRouterState state) {
      final isLoading = authProvider.isLoading;
      final isAuthenticated = authProvider.isAuthenticated;
      final role = authProvider.currentRole;
      final isLoggingIn = state.matchedLocation == '/login';

      if (isLoading) return null;

      // If not logged in, force /login
      if (!isAuthenticated) {
        return isLoggingIn ? null : '/login';
      }

      // If logged in and on /login, redirect to their role home
      if (isLoggingIn) {
        switch (role) {
          case UserRole.student:
            return '/student';
          case UserRole.teacher:
            return '/teacher';
          case UserRole.director:
            return '/director';
          default:
            return '/login';
        }
      }

      // Role authorization guards
      final loc = state.matchedLocation;
      if (loc.startsWith('/director') && role != UserRole.director) {
        return role == UserRole.teacher ? '/teacher' : '/student';
      }
      if (loc.startsWith('/teacher') && role != UserRole.teacher && role != UserRole.director) {
        return '/student';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/student',
        builder: (context, state) => const StudentMainScaffold(),
      ),
      GoRoute(
        path: '/teacher',
        builder: (context, state) => const TeacherMainScaffold(),
      ),
      GoRoute(
        path: '/director',
        builder: (context, state) => const DirectorMainScaffold(),
      ),
    ],
  );
}
