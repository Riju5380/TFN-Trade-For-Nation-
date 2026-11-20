import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// A selectable pill used for category filters (All / Stock Market /
/// Trading) on the Courses and News screens.
///
/// Selected = light-green fill and green text; unselected = card color with a
/// hairline border. Built on plain widgets (not Material's `FilterChip`) so
/// the selected state never shows the extra check mark or elevation.
class TfnPillChip extends StatelessWidget {
  /// The chip text.
  final String label;

  /// Whether this chip is the active filter.
  final bool selected;

  /// Called when the chip is tapped.
  final VoidCallback onTap;

  /// Constructs a [TfnPillChip].
  const TfnPillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primaryContainer
                : scheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            border: Border.all(
              color: selected ? scheme.primaryContainer : scheme.outlineVariant,
            ),
          ),
          child: Text(
            label,
            style: textTheme.bodyLarge?.copyWith(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
