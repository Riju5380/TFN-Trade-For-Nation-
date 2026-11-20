import 'package:flutter/material.dart';

/// A circular, softly bordered icon button — the style used for the
/// Support (headset) button in the top bar and similar small actions.
///
/// Why a custom widget: the redesign uses a round card-colored button with a
/// hairline border instead of Material's plain [IconButton], and several
/// screens need exactly the same look.
class TfnRoundIconButton extends StatelessWidget {
  /// The icon drawn in the middle of the circle.
  final IconData icon;

  /// Called when the button is tapped.
  final VoidCallback onPressed;

  /// Accessibility label and long-press tooltip.
  final String tooltip;

  /// Diameter of the circle in logical pixels.
  final double size;

  /// When `true`, a small notification dot is drawn on the icon.
  final bool showBadge;

  /// Constructs a [TfnRoundIconButton].
  const TfnRoundIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 46,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final iconWidget = Icon(icon, color: scheme.onSurface, size: size * 0.48);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: CircleBorder(side: BorderSide(color: scheme.outlineVariant)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: showBadge ? Badge(child: iconWidget) : iconWidget,
            ),
          ),
        ),
      ),
    );
  }
}
