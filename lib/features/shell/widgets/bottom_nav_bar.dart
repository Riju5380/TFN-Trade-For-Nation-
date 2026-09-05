import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/haptics/haptics_provider.dart';

/// Bottom navigation bar widget hosting the 5 main tabs of TFN
/// (Home, Community Chat, Market, Courses, News).
///
/// Interacts directly with [StatefulNavigationShell] to switch branches while
/// maintaining independent sub-route back-stacks for each tab. Plays a very
/// light haptic tick on every tab switch, unless the user has turned it off
/// on the Profile screen (see `hapticsEnabledProvider`).
class BottomNavBar extends ConsumerWidget {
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
  /// to its initial root location. [selectionClick] — the lightest haptic
  /// Flutter exposes, the same one segmented controls/pickers use — plays
  /// first, only when [hapticsEnabled] is true.
  void _onDestinationSelected(bool hapticsEnabled, int index) {
    if (hapticsEnabled) HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watched (not just read in the tap handler) so this provider is
    // created — and its async restore-from-storage given time to finish —
    // as soon as the shell mounts, rather than only on the very first tap.
    // Reading it cold at tap time would otherwise race the restore and
    // silently use the pre-restore default for that first tap.
    final hapticsEnabled = ref.watch(hapticsEnabledProvider);

    return NavigationBar(
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: (index) =>
          _onDestinationSelected(hapticsEnabled, index),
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
