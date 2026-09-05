import 'package:flutter/material.dart';

/// Reusable quick-action card widget used on the Home screen launcher.
///
/// Displays an [icon], a text [label], and an optional [subtitle] inside a
/// styled card, triggering [onTap] when tapped by the user.
///
/// Renders in one of two layouts:
/// - Vertical tile (default): icon above label above subtitle — used for the
///   grid-style cards (Live Calls, News, IPOs, Certifications).
/// - Horizontal row (`horizontal: true`): icon left, label+subtitle right —
///   used for full-width cards (Courses, Community Chat). Set [filled] for
///   the extra-high-emphasis solid-primary-background variant (Virtual
///   Trading), which always renders horizontally with a circular trailing
///   arrow regardless of [horizontal].
class QuickActionBlock extends StatelessWidget {
  /// The title label of the quick-action item.
  final String label;

  /// The icon symbol representing the quick-action item.
  final IconData icon;

  /// Callback executed when the quick-action tile is tapped.
  final VoidCallback onTap;

  /// Optional short descriptive line shown below/beside [label].
  final String? subtitle;

  /// Optional custom color for the icon. Defaults to primary color if null.
  final Color? iconColor;

  /// Whether to render the high-emphasis filled (solid primary background)
  /// style used for the single featured tile on the Home screen.
  final bool filled;

  /// Whether to render the icon-left/text-right row layout instead of the
  /// default vertical tile layout. Ignored (treated as true) when [filled].
  final bool horizontal;

  /// Optional trailing icon shown at the end of a horizontal row card (e.g.
  /// a chevron on the Community Chat card). Ignored for vertical tiles and
  /// for [filled] cards (which always show a circular arrow).
  final IconData? trailingIcon;

  /// Renders [subtitle] in the primary color instead of the muted default —
  /// used for the Community Chat card's highlighted activity line.
  final bool highlightSubtitle;

  /// Shows a small notification dot on the icon — e.g. an unseen Live Call
  /// (see `live_calls_provider.dart`'s `hasUnseenCall`).
  final bool showBadge;

  /// Constructs a [QuickActionBlock] widget.
  const QuickActionBlock({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.iconColor,
    this.filled = false,
    this.horizontal = false,
    this.trailingIcon,
    this.highlightSubtitle = false,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final Color backgroundColor =
        filled ? colorScheme.primary : theme.cardColor;
    final Color foregroundColor =
        filled ? colorScheme.onPrimary : colorScheme.onSurface;
    final Color subtitleColor = filled
        ? colorScheme.onPrimary.withValues(alpha: 0.85)
        : colorScheme.onSurfaceVariant;
    final Color effectiveIconColor =
        filled ? colorScheme.onPrimary : (iconColor ?? colorScheme.primary);
    final Color iconBackground = filled
        ? colorScheme.onPrimary.withValues(alpha: 0.16)
        : effectiveIconColor.withValues(alpha: 0.12);

    final bool useRowLayout = filled || horizontal;

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(12),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: filled
                ? null
                : Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: useRowLayout
              ? _buildRowContent(theme, foregroundColor, subtitleColor,
                  iconBackground, effectiveIconColor)
              : _buildTileContent(theme, foregroundColor, subtitleColor,
                  iconBackground, effectiveIconColor),
        ),
      ),
    );
  }

  /// Wraps [icon] in a small notification dot when [showBadge] is set,
  /// otherwise returns it unchanged.
  Widget _badged(Widget icon) {
    if (!showBadge) return icon;
    return Badge(child: icon);
  }

  Widget _buildTileContent(
    ThemeData theme,
    Color foregroundColor,
    Color subtitleColor,
    Color iconBackground,
    Color effectiveIconColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(10),
          ),
          child: _badged(Icon(icon, size: 20, color: effectiveIconColor)),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(color: foregroundColor),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: theme.textTheme.bodySmall?.copyWith(color: subtitleColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }

  Widget _buildRowContent(
    ThemeData theme,
    Color foregroundColor,
    Color subtitleColor,
    Color iconBackground,
    Color effectiveIconColor,
  ) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(filled ? 12 : 10),
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: _badged(
              Icon(icon, size: filled ? 26 : 22, color: effectiveIconColor)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: (filled
                        ? theme.textTheme.titleMedium
                        : theme.textTheme.titleSmall)
                    ?.copyWith(
                  color: foregroundColor,
                  fontWeight: filled ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: filled
                        ? subtitleColor
                        : (highlightSubtitle
                            ? theme.colorScheme.primary
                            : subtitleColor),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (filled)
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.arrow_forward_rounded,
                size: 18, color: effectiveIconColor),
          )
        else if (trailingIcon != null)
          Icon(trailingIcon,
              size: 20, color: theme.colorScheme.onSurfaceVariant),
      ],
    );
  }
}
