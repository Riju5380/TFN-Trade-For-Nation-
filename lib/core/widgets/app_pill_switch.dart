import 'package:flutter/material.dart';

/// One choice of an [AppPillSwitch]: the [value] it stands for and the
/// [label] shown on it.
class AppPillOption<T> {
  /// The value this choice selects.
  final T value;

  /// The text shown on the pill.
  final String label;

  /// Constructs an [AppPillOption].
  const AppPillOption(this.value, this.label);
}

/// A row of equal-width text pills where exactly one is selected (filled
/// green) — used for choices like Appearance (System / Light / Dark).
///
/// Plain text only, so short words never wrap the way they do inside
/// Material's [SegmentedButton] (which adds a tick icon to the selected
/// segment and squeezes the label).
class AppPillSwitch<T> extends StatelessWidget {
  /// The choices, left to right.
  final List<AppPillOption<T>> options;

  /// The currently selected value.
  final T selected;

  /// Called with the tapped choice's value.
  final ValueChanged<T> onChanged;

  /// Constructs an [AppPillSwitch].
  const AppPillSwitch({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                button: true,
                selected: options[i].value == selected,
                child: Material(
                  color: options[i].value == selected
                      ? colors.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onChanged(options[i].value),
                    child: SizedBox(
                      height: 40,
                      child: Center(
                        child: Text(
                          options[i].label,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: options[i].value == selected
                                ? colors.onPrimary
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
