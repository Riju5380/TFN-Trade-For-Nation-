import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/haptics/haptics_provider.dart';
import '../../../core/icons/tfn_icons.dart';

/// Bottom navigation bar hosting the main tabs of TFN (Home, Community Chat,
/// Market when paper trading is on, Courses, News).
///
/// Drawn as a rounded bar floating just above the bottom edge. Every tab
/// keeps its label; the selected tab gets a soft green pill and a bolder
/// icon. Interacts directly with [StatefulNavigationShell] to switch
/// branches while maintaining independent sub-route back-stacks for each
/// tab, and plays a very light haptic tick on every tab switch unless the
/// user has turned it off on the Profile screen (see `hapticsEnabledProvider`).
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
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // Must match the branches in app_router.dart.
    const tabs = <(String, TfnIconShape?, IconData?)>[
      ('Home', TfnIcons.home, null),
      ('Chat', TfnIcons.chat, null),
      if (kPaperTradingEnabled) ('Market', null, Icons.show_chart),
      ('Courses', TfnIcons.courses, null),
      ('News', TfnIcons.news, null),
    ];

    // A soft fade of the page colour behind the bar keeps page content that
    // scrolls underneath it from clashing with the bar's edges.
    final pageColor = theme.scaffoldBackgroundColor;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            pageColor.withValues(alpha: 0),
            pageColor.withValues(alpha: 0.92),
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: theme.cardTheme.color ?? colors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colors.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: colors.brightness == Brightness.dark ? 0.5 : 0.16,
                ),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: TfnNavItem(
                    label: tabs[i].$1,
                    shape: tabs[i].$2,
                    fallbackIcon: tabs[i].$3,
                    selected: navigationShell.currentIndex == i,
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

/// One tab of the [BottomNavBar]: an icon over a label, with a soft pill
/// behind both when [selected].
///
/// Uses a [TfnIconShape] (the app's own icons) when given, else a regular
/// Material [fallbackIcon] (used only by the Market tab).
class TfnNavItem extends StatelessWidget {
  /// The tab's text label.
  final String label;

  /// The custom icon to draw, if any.
  final TfnIconShape? shape;

  /// A Material icon to use when there is no custom [shape].
  final IconData? fallbackIcon;

  /// Whether this is the active tab.
  final bool selected;

  /// Called when the tab is tapped.
  final VoidCallback onTap;

  /// Constructs a [TfnNavItem].
  const TfnNavItem({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.shape,
    this.fallbackIcon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = selected ? colors.primary : colors.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Center(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 74,
            height: 56,
            decoration: BoxDecoration(
              color: selected ? colors.primaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (shape != null)
                  TfnIcon(shape!, size: 24, color: color, active: selected)
                else
                  Icon(fallbackIcon, size: 24, color: color),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
