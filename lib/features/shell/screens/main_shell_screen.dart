import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/dynamic_top_bar.dart';

/// Main shell screen wrapper hosting the primary navigation structure.
///
/// Contains the dynamic top app bar, the active tab's screen (via
/// [navigationShell]), and the 5-tab bottom navigation bar (Home,
/// Community Chat, Market, Courses, News).
///
/// Also owns the Android/gesture back-button behavior for the whole shell,
/// via [PopScope]: pressing back from any tab other than Home switches to
/// Home first, matching what most Android users expect; only pressing back
/// again once already on Home shows a "quit the app?" confirmation. This
/// only applies while a tab itself is on screen — a pushed top-level route
/// (Wallet, Course Detail, Profile, etc.) still pops normally, since this
/// [PopScope] lives on the shell below those, not around them.
class MainShellScreen extends StatelessWidget {
  /// The navigation shell provided by [StatefulShellRoute.indexedStack].
  final StatefulNavigationShell navigationShell;

  /// Constructs a [MainShellScreen] widget.
  const MainShellScreen({
    super.key,
    required this.navigationShell,
  });

  /// Shows the "quit the app?" confirmation dialog, resolving to whether
  /// the user confirmed.
  Future<bool> _confirmExit(BuildContext context) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quit TFN?'),
        content: const Text('Are you sure you want to exit the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    return shouldExit ?? false;
  }

  /// Handles a back-button press caught by [PopScope]: switches to Home
  /// first if another tab is active, otherwise asks for exit confirmation
  /// and exits the app (rather than popping to a blank screen) if
  /// confirmed.
  Future<void> _onBackPressed(BuildContext context) async {
    if (navigationShell.currentIndex != 0) {
      navigationShell.goBranch(0);
      return;
    }
    if (await _confirmExit(context)) {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _onBackPressed(context);
      },
      child: Scaffold(
        // The bottom bar floats: pages run behind it, and each page adds its
        // own bottom space (read from MediaQuery) so nothing stays hidden.
        extendBody: true,
        appBar: DynamicTopBar(
          currentIndex: navigationShell.currentIndex,
        ),
        body: navigationShell,
        bottomNavigationBar: BottomNavBar(
          navigationShell: navigationShell,
        ),
      ),
    );
  }
}
