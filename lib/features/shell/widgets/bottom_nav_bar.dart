import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Bottom navigation bar widget hosting the 5 main tabs of TFN
/// (Home, Community Chat, Market, Courses, News).
///
/// Interacts directly with [StatefulNavigationShell] to switch branches while
/// maintaining independent sub-route back-stacks for each tab.
class BottomNavBar extends StatelessWidget {
  /// The navigation shell managing tab branch state.
  final StatefulNavigationShell navigationShell;

  /// Constructs a [BottomNavBar] widget.
  const BottomNavBar({
    super.key,
    required this.navigationShell,
  });

  /// Switches the active branch to [index].
  ///
  /// If the current tab is tapped again, resets that tab's navigation stack
  /// to its initial root location.
  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: _onDestinationSelected,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.forum_outlined),
          selectedIcon: Icon(Icons.forum),
          label: 'Chat',
        ),
        NavigationDestination(
          icon: Icon(Icons.show_chart_outlined),
          selectedIcon: Icon(Icons.show_chart),
          label: 'Market',
        ),
        NavigationDestination(
          icon: Icon(Icons.school_outlined),
          selectedIcon: Icon(Icons.school),
          label: 'Courses',
        ),
        NavigationDestination(
          icon: Icon(Icons.newspaper_outlined),
          selectedIcon: Icon(Icons.newspaper),
          label: 'News',
        ),
      ],
    );
  }
}
