import 'package:flutter/material.dart';

/// A small spaced-out monospace section heading such as "MY LEARNING",
/// "ACCOUNT" or "PREFERENCES" on the Profile screen.
///
/// The text is upper-cased here, so callers can pass natural-case text.
class TfnSectionLabel extends StatelessWidget {
  /// The heading text (shown upper-case).
  final String text;

  /// Constructs a [TfnSectionLabel].
  const TfnSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 1.6,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
