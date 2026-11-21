import 'package:flutter/material.dart';

/// A rounded white card holding several [ProfileRow]s, separated by hairline
/// dividers — one per section of the Profile page ("My learning", "Account",
/// "Help and legal").
class ProfileGroup extends StatelessWidget {
  /// The rows to show, top to bottom.
  final List<Widget> children;

  /// Constructs a [ProfileGroup].
  const ProfileGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(height: 1, color: scheme.outlineVariant),
          ],
        ],
      ),
    );
  }
}

/// One row inside a [ProfileGroup]: a green icon tile, a title with a grey
/// subtitle, and — when [onTap] is set — a chevron.
class ProfileRow extends StatelessWidget {
  /// The icon drawn in the green tile.
  final IconData icon;

  /// Bold line, e.g. "Email".
  final String title;

  /// Grey line under the title, e.g. the email address.
  final String subtitle;

  /// Called when the row is tapped. `null` makes it a plain read-only row.
  final VoidCallback? onTap;

  /// Constructs a [ProfileRow].
  const ProfileRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 24, color: scheme.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded,
                  size: 26, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

/// One of the three small number tiles under the profile card
/// ("3 Courses", "0 Certificates", "0 Notes").
class ProfileStatTile extends StatelessWidget {
  /// The big number.
  final int value;

  /// The grey caption under it.
  final String label;

  /// Constructs a [ProfileStatTile].
  const ProfileStatTile({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Text(
            '$value',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
              color: scheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
