import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/responsive_scaffold.dart';
import '../../providers/auth_provider.dart';
import '../shared/ai_chat_screen.dart';
import 'student_claims_screen.dart';
import 'student_history_screen.dart';
import 'student_home_screen.dart';
import 'student_timetable_screen.dart';

class StudentMainScaffold extends StatefulWidget {
  const StudentMainScaffold({super.key});

  @override
  State<StudentMainScaffold> createState() => _StudentMainScaffoldState();
}

class _StudentMainScaffoldState extends State<StudentMainScaffold> {
  // Section 16: Timetable is the default landing screen after login for students
  int _currentIndex = 1;

  @override
  Widget build(BuildContext context) {
    final authProv = context.watch<AuthProvider>();

    final destinations = const [
      NavDestinationItem(
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        label: AppStrings.navHome,
        route: '/student/home',
      ),
      NavDestinationItem(
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
        label: AppStrings.navTimetable,
        route: '/student/timetable',
      ),
      NavDestinationItem(
        icon: Icons.history_rounded,
        selectedIcon: Icons.history_rounded,
        label: AppStrings.navHistory,
        route: '/student/history',
      ),
      NavDestinationItem(
        icon: Icons.assignment_late_outlined,
        selectedIcon: Icons.assignment_late_rounded,
        label: AppStrings.navClaims,
        route: '/student/claims',
      ),
      NavDestinationItem(
        icon: Icons.auto_awesome_outlined,
        selectedIcon: Icons.auto_awesome_rounded,
        label: AppStrings.navAssistant,
        route: '/student/assistant',
      ),
    ];

    Widget body;
    String title;

    switch (_currentIndex) {
      case 0:
        title = AppStrings.navHome;
        body = StudentHomeScreen(
          onGoToTimetable: () => setState(() => _currentIndex = 1),
          onGoToClaims: () => setState(() => _currentIndex = 3),
        );
        break;
      case 1:
        title = AppStrings.navTimetable;
        body = const StudentTimetableScreen();
        break;
      case 2:
        title = AppStrings.navHistory;
        body = const StudentHistoryScreen();
        break;
      case 3:
        title = AppStrings.navClaims;
        body = const StudentClaimsScreen();
        break;
      case 4:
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
