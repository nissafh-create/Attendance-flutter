import 'package:flutter/material.dart';
import '../constants/app_strings.dart';

class NavDestinationItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String route;

  const NavDestinationItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.route,
  });
}

class ResponsiveScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<NavDestinationItem> destinations;
  final int currentIndex;
  final ValueChanged<int> onNavigationIndexChanged;
  final List<Widget>? actions;
  final VoidCallback? onLogout;
  final VoidCallback? onOpenAi;
  final Widget? floatingActionButton;

  const ResponsiveScaffold({
    super.key,
    required this.title,
    required this.body,
    required this.destinations,
    required this.currentIndex,
    required this.onNavigationIndexChanged,
    this.actions,
    this.onLogout,
    this.onOpenAi,
    this.floatingActionButton,
  });

  static const double wideBreakpoint = 800.0;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= wideBreakpoint;

    final allActions = <Widget>[
      ...?actions,
      if (onOpenAi != null)
        IconButton(
          tooltip: AppStrings.aiAssistantTitle,
          icon: const Icon(Icons.auto_awesome_rounded),
          onPressed: onOpenAi,
        ),
      if (onLogout != null)
        IconButton(
          tooltip: AppStrings.logout,
          icon: const Icon(Icons.logout_rounded),
          onPressed: () => _confirmLogout(context),
        ),
    ];

    if (!isWide) {
      // Mobile Layout: Top AppBar + Content + Bottom NavigationBar
      return Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: allActions,
        ),
        body: SafeArea(
          child: body,
        ),
        floatingActionButton: floatingActionButton ??
            (onOpenAi != null
                ? FloatingActionButton.extended(
                    onPressed: onOpenAi,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text(AppStrings.navAssistant),
                  )
                : null),
        bottomNavigationBar: NavigationBar(
          selectedIndex: currentIndex.clamp(0, destinations.length - 1),
          onDestinationSelected: onNavigationIndexChanged,
          destinations: destinations.map((d) {
            return NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            );
          }).toList(),
        ),
      );
    }

    // Wide Screen / Web / Tablet Layout: NavigationRail + Centered Content
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: allActions,
      ),
      floatingActionButton: floatingActionButton ??
          (onOpenAi != null
              ? FloatingActionButton.extended(
                  onPressed: onOpenAi,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text(AppStrings.navAssistant),
                )
              : null),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: currentIndex.clamp(0, destinations.length - 1),
            onDestinationSelected: onNavigationIndexChanged,
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.only(top: 8.0, bottom: 16.0),
              child: Icon(
                Icons.school_rounded,
                size: 32,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            destinations: destinations.map((d) {
              return NavigationRailDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: Text(d.label),
              );
            }).toList(),
          ),
          const VerticalDivider(thickness: 1, width: 1, color: Color(0xFFE5E7EB)),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: body,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.logout),
        content: const Text(AppStrings.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onLogout?.call();
            },
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
    );
  }
}
