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

    // Center (shrink-wrapped) keeps the chip at its own 36px height even when a
    // parent such as a horizontal ListView forces a taller row; without it the
    // chip stretched to the row height and its text sat at the top.
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 36,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: selected
                  ? scheme.primaryContainer
                  : scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
              border: Border.all(
                color:
                    selected ? scheme.primaryContainer : scheme.outlineVariant,
              ),
            ),
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                height: 1.2,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
