import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/widgets/responsive_scaffold.dart';
import '../../providers/auth_provider.dart';
import '../shared/ai_chat_screen.dart';
import 'director_audit_screen.dart';
import 'director_claims_screen.dart';
import 'director_dashboard_screen.dart';
import 'director_timetable_screen.dart';
import 'director_users_screen.dart';

class DirectorMainScaffold extends StatefulWidget {
  const DirectorMainScaffold({super.key});

  @override
  State<DirectorMainScaffold> createState() => _DirectorMainScaffoldState();
}

class _DirectorMainScaffoldState extends State<DirectorMainScaffold> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authProv = context.watch<AuthProvider>();

    final destinations = const [
      NavDestinationItem(
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
        label: AppStrings.navDashboard,
        route: '/director/dashboard',
      ),
      NavDestinationItem(
        icon: Icons.people_outline_rounded,
        selectedIcon: Icons.people_rounded,
        label: AppStrings.navUsers,
        route: '/director/users',
      ),
      NavDestinationItem(
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
        label: AppStrings.navTimetable,
        route: '/director/timetable',
      ),
      NavDestinationItem(
        icon: Icons.gavel_outlined,
        selectedIcon: Icons.gavel_rounded,
        label: AppStrings.navClaims,
        route: '/director/claims',
      ),
      NavDestinationItem(
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long_rounded,
        label: AppStrings.navAudit,
        route: '/director/audit',
      ),
      NavDestinationItem(
        icon: Icons.auto_awesome_outlined,
        selectedIcon: Icons.auto_awesome_rounded,
        label: AppStrings.navAssistant,
        route: '/director/assistant',
      ),
    ];

    Widget body;
    String title;

    switch (_currentIndex) {
      case 0:
        title = AppStrings.directorDashboard;
        body = DirectorDashboardScreen(
          onGoToClaims: () => setState(() => _currentIndex = 3),
          onGoToUsers: () => setState(() => _currentIndex = 1),
        );
        break;
      case 1:
        title = AppStrings.manageUsers;
        body = const DirectorUsersScreen();
        break;
      case 2:
        title = 'Gestion Emploi du Temps';
        body = const DirectorTimetableScreen();
        break;
      case 3:
        title = AppStrings.escalatedClaims;
        body = const DirectorClaimsScreen();
        break;
      case 4:
        title = AppStrings.auditTrail;
        body = const DirectorAuditScreen();
        break;
      case 5:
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
