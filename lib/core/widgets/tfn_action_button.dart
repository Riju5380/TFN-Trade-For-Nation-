import 'package:flutter/material.dart';

/// A round 44px button with a thin outline, used for the top bar's actions
/// (Support, Notifications, Profile...).
///
/// [child] is the icon (or initials) drawn in the middle; [tooltip] doubles
/// as the accessibility label. Set [filled] for the highlighted look used by
/// the profile avatar (green outline + soft green fill).
class TfnActionButton extends StatelessWidget {
  /// What to draw inside the circle.
  final Widget child;

  /// Accessibility label and long-press hint.
  final String tooltip;

  /// Called when the button is tapped.
  final VoidCallback onPressed;

  /// Whether to use the highlighted (green) look.
  final bool filled;

  /// Constructs a [TfnActionButton].
  const TfnActionButton({
    super.key,
    required this.child,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color:
              filled ? colors.primaryContainer : colors.surfaceContainerLowest,
          shape: CircleBorder(
            side: BorderSide(
              color: filled ? colors.primary : colors.outlineVariant,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: IconTheme(
                  data: IconThemeData(
                    color: filled ? colors.primary : colors.onSurface,
                    size: 22,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
