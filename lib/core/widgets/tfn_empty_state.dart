import 'package:flutter/material.dart';

/// A centered "nothing here yet" / "locked" message: a big tinted icon
/// circle, a title, a short explanation and an optional action button.
///
/// Used by Community Chat (locked), Certifications and My Notes (empty),
/// and error/empty states elsewhere, so every empty screen looks the same.
class TfnEmptyState extends StatelessWidget {
  /// The icon shown inside the tinted circle.
  final IconData icon;

  /// Bold heading, e.g. "No certificates yet".
  final String title;

  /// Short supporting text under the title.
  final String message;

  /// Label of the optional action button. Hidden when `null`.
  final String? actionLabel;

  /// Called when the action button is pressed.
  final VoidCallback? onAction;

  /// Constructs a [TfnEmptyState].
  const TfnEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 64, color: scheme.primary),
            ),
            const SizedBox(height: 32),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 28),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
