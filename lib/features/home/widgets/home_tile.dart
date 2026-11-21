import 'package:flutter/material.dart';

/// One of the four coloured quick-access tiles on Home (Live calls,
/// Community, My notes, Certificates).
///
/// Each tile has its own accent colour: a tinted background with a matching
/// outline, a solid rounded icon square, a chevron, a bold title and a short
/// subtitle, with faint decorative rings in the corner. The tint is blended
/// from the accent onto the card colour, so it works in light and dark.
class HomeTile extends StatelessWidget {
  /// Bold title, e.g. "Live calls".
  final String title;

  /// Short grey line under the title, e.g. "Expert calls".
  final String subtitle;

  /// The icon drawn on the solid accent square.
  final IconData icon;

  /// The tile's accent colour.
  final Color accent;

  /// Called when the tile is tapped.
  final VoidCallback onTap;

  /// When `true`, a small notification dot is drawn on the icon.
  final bool showBadge;

  /// Constructs a [HomeTile].
  const HomeTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final base = scheme.surfaceContainerLowest;
    Color tint(double amount) =>
        Color.alphaBlend(accent.withValues(alpha: amount), base);

    final iconWidget = Icon(icon, size: 28, color: Colors.white);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          height: 168,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: 0.38)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [tint(0.16), tint(0.05)],
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                // Decorative rings in the bottom-right corner.
                Positioned(
                  right: -34,
                  bottom: -34,
                  child: _Rings(color: accent.withValues(alpha: 0.18)),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: showBadge
                                  ? Badge(child: iconWidget)
                                  : iconWidget,
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.chevron_right_rounded,
                              size: 26, color: accent),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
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

/// Two thin concentric rings used as the tile's corner decoration.
class _Rings extends StatelessWidget {
  final Color color;

  const _Rings({required this.color});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        for (final size in const [150.0, 104.0])
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 1.4),
            ),
          ),
      ],
    );
  }
}

/// Accent colours of the four Home tiles.
class HomeTileColors {
  HomeTileColors._();

  /// Live calls — burnt orange.
  static const Color liveCalls = Color(0xFFA5601F);

  /// Community — green.
  static const Color community = Color(0xFF3F803F);

  /// My notes — slate blue.
  static const Color notes = Color(0xFF3A6B86);

  /// Certificates — gold.
  static const Color certificates = Color(0xFFA07B2C);
}
