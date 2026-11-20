import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// A rounded two-or-more option toggle (Email | Phone, Explore | Purchased,
/// Call me | WhatsApp me).
///
/// The selected option gets the light-green fill with green text; the others
/// stay on the card color. Why not Material's `SegmentedButton`: the design
/// uses a single pill outline with flat halves, and needs an optional count
/// bubble ("Purchased 3") next to a label, which `SegmentedButton` can't do.
class TfnSegmentedToggle extends StatelessWidget {
  /// The text of each option, in order.
  final List<String> labels;

  /// Index of the currently selected option.
  final int selectedIndex;

  /// Called with the tapped option's index.
  final ValueChanged<int> onChanged;

  /// Optional leading icon per option, same length as [labels] when given.
  final List<IconData?>? icons;

  /// Optional small count bubble per option (e.g. purchased courses), same
  /// length as [labels] when given. `null` entries show no bubble.
  final List<int?>? counts;

  /// When `true`, the selected option shows a check mark before its label.
  final bool showCheckOnSelected;

  /// Indexes of options that are shown dimmed and ignore taps (for example
  /// the Email option on Forgot Password while email OTP is switched off).
  final Set<int> disabledIndexes;

  /// Constructs a [TfnSegmentedToggle].
  const TfnSegmentedToggle({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.icons,
    this.counts,
    this.showCheckOnSelected = false,
    this.disabledIndexes = const {},
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: _Segment(
                label: labels[i],
                icon: icons?[i],
                count: counts?[i],
                selected: i == selectedIndex,
                showCheck: showCheckOnSelected,
                enabled: !disabledIndexes.contains(i),
                textTheme: textTheme,
                scheme: scheme,
                onTap: () => onChanged(i),
              ),
            ),
        ],
      ),
    );
  }
}

/// One option inside [TfnSegmentedToggle].
class _Segment extends StatelessWidget {
  final String label;
  final IconData? icon;
  final int? count;
  final bool selected;
  final bool showCheck;
  final bool enabled;
  final TextTheme textTheme;
  final ColorScheme scheme;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.icon,
    required this.count,
    required this.selected,
    required this.showCheck,
    required this.enabled,
    required this.textTheme,
    required this.scheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground =
        selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          onTap: enabled ? onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected && showCheck) ...[
                  Icon(Icons.check, size: 18, color: foreground),
                  const SizedBox(width: 6),
                ] else if (icon != null) ...[
                  Icon(icon, size: 18, color: foreground),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                    decoration: BoxDecoration(
                      color: selected
                          ? scheme.surfaceContainerLowest
                          : scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                    child: Text(
                      '$count',
                      style: textTheme.labelMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
