/// Shared widget for TFN (Trade For Nation).
///
/// A small, centered icon + message (+ optional retry button) used for
/// locked/error/empty states across the Courses feature (course list,
/// detail, exam screen, certificates) — extracted here per CLAUDE.md's coding conventions
/// shared-widget rule since the same treatment repeats at 4+ call sites.
library;

import 'package:flutter/material.dart';

/// Displays [message] centered under an [icon], with an optional [onRetry]
/// button.
class AppInlineMessage extends StatelessWidget {
  /// The message to display.
  final String message;

  /// Icon shown above the message.
  final IconData icon;

  /// Called when the "Retry" button is tapped. Omit to hide the button —
  /// e.g. for a 403 authorization failure, where retrying won't help.
  final VoidCallback? onRetry;

  /// Constructs an [AppInlineMessage].
  const AppInlineMessage({
    super.key,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}
