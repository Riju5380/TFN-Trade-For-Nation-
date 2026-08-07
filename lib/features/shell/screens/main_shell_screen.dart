import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/dynamic_top_bar.dart';

/// Main shell screen wrapper hosting the primary navigation structure.
///
/// Contains the dynamic top app bar, the active tab's screen (via [navigationShell]),
/// and the 5-tab bottom navigation bar (Home, Community Chat, Market, Courses, News).
class MainShellScreen extends StatelessWidget {
  /// The navigation shell provided by [StatefulShellRoute.indexedStack].
  final StatefulNavigationShell navigationShell;

  /// Constructs a [MainShellScreen] widget.
  const MainShellScreen({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DynamicTopBar(
        currentIndex: navigationShell.currentIndex,
      ),
      body: navigationShell,
      bottomNavigationBar: BottomNavBar(
        navigationShell: navigationShell,
      ),
    );
  }
}
