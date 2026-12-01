import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/responsive_scaffold.dart';
import '../../models/session_model.dart';
import '../../providers/auth_provider.dart';
import '../shared/ai_chat_screen.dart';
import 'teacher_claims_screen.dart';
import 'teacher_home_screen.dart';
import 'teacher_session_attendance_screen.dart';
import 'teacher_timetable_screen.dart';

class TeacherMainScaffold extends StatefulWidget {
  const TeacherMainScaffold({super.key});

  @override
  State<TeacherMainScaffold> createState() => _TeacherMainScaffoldState();
}

class _TeacherMainScaffoldState extends State<TeacherMainScaffold> {
  // Section 16: Timetable is the default landing screen after login for teachers
  int _currentIndex = 1;

  void _openAttendanceSheet(SessionModel session) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TeacherSessionAttendanceScreen(session: session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProv = context.watch<AuthProvider>();

    final destinations = const [
      NavDestinationItem(
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: AppStrings.navHome,
        route: '/teacher/home',
      ),
      NavDestinationItem(
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
        label: AppStrings.navTimetable,
        route: '/teacher/timetable',
      ),
      NavDestinationItem(
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment_rounded,
        label: AppStrings.navClaims,
        route: '/teacher/claims',
      ),
      NavDestinationItem(
        icon: Icons.auto_awesome_outlined,
        selectedIcon: Icons.auto_awesome_rounded,
        label: AppStrings.navAssistant,
        route: '/teacher/assistant',
      ),
    ];

    Widget body;
    String title;

    switch (_currentIndex) {
      case 0:
        title = 'Espace Enseignant';
        body = TeacherHomeScreen(
          onOpenAttendanceSheet: _openAttendanceSheet,
          onGoToClaims: () => setState(() => _currentIndex = 2),
        );
        break;
      case 1:
        title = AppStrings.navTimetable;
        body = TeacherTimetableScreen(
          onOpenAttendance: _openAttendanceSheet,
        );
        break;
      case 2:
        title = AppStrings.navClaims;
        body = const TeacherClaimsScreen();
        break;
      case 3:
      default:
        title = AppStrings.aiAssistantTitle;
        body = const AiChatScreen();
        break;
    }

    return ResponsiveScaffold(
      title: title,
      body: body,
      destinations: destinations,
      currentIndex: _currentIndex,
      onNavigationIndexChanged: (index) => setState(() => _currentIndex = index),
      onLogout: () => authProv.signOut(),
    );
  }
}
