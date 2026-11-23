import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/haptics/haptics_provider.dart';
import '../../../core/theme/app_theme.dart';

/// Bottom padding a scrolling list needs so its last row can scroll clear of
/// the floating [BottomNavBar] (64 bar + 10 margin + room for the phone's
/// gesture area + a little air). Without it the last row stays hidden behind
/// the bar and cannot be tapped.
const double floatingNavClearance = 110;

/// Floating bottom navigation bar hosting the 5 main tabs of TFN
/// (Home, Community Chat, Market, Courses, News).
///
/// Drawn as a rounded "pill" that floats above the page with a soft shadow
/// and side margins, instead of Material's full-width `NavigationBar` — the
/// page scrolls underneath it (the shell's `Scaffold` uses `extendBody`).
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

  /// The five tabs, in the same order as the router's shell branches.
  /// Market (Paper Trading) sits in the centre.
  static const List<_NavTab> _tabs = [
    _NavTab('Home', Icons.home_outlined, Icons.home_rounded),
    _NavTab('Chat', Icons.forum_outlined, Icons.forum_rounded),
    _NavTab('Market', Icons.candlestick_chart_outlined,
        Icons.candlestick_chart_rounded),
    _NavTab('Courses', Icons.menu_book_outlined, Icons.menu_book_rounded),
    _NavTab('News', Icons.newspaper_outlined, Icons.newspaper_rounded),
  ];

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
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Container(
          height: 64,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            border: Border.all(color: scheme.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: scheme.onSurface.withValues(alpha: 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: TfnNavItem(
                    label: _tabs[i].label,
                    icon: _tabs[i].icon,
                    selectedIcon: _tabs[i].selectedIcon,
                    selected: i == navigationShell.currentIndex,
                    onTap: () => _onDestinationSelected(hapticsEnabled, i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Static description of one tab: its label and its two icons.
class _NavTab {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _NavTab(this.label, this.icon, this.selectedIcon);
}

/// One tab button inside [BottomNavBar]: an icon over a small
/// label. The selected tab gets a light-green pill behind it.
///
/// Public (not private) so widget tests can find a specific tab with
/// `find.widgetWithText(TfnNavItem, 'Home')`.
class TfnNavItem extends StatelessWidget {
  /// Tab label shown under the icon.
  final String label;

  /// Icon used when the tab is not selected.
  final IconData icon;

  /// Icon used when the tab is selected.
  final IconData selectedIcon;

  /// Whether this tab is the active one.
  final bool selected;

  /// Called when the tab is tapped.
  final VoidCallback onTap;

  /// Constructs a [TfnNavItem].
  const TfnNavItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: selected ? scheme.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? selectedIcon : icon, size: 24, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: textTheme.labelMedium?.copyWith(
                  fontSize: 11,
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
