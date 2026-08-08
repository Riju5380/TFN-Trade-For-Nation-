/// Widget for the Community Chat feature.
///
/// Shown to users who haven't purchased a course yet — Community Chat is
/// gated behind course purchase, per REQUIREMENTS.md §3.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Upsell prompt suggesting the user purchase a course to unlock Community Chat.
class UnlockPrompt extends StatelessWidget {
  /// Constructs an [UnlockPrompt].
  const UnlockPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                color:
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.forum_outlined,
                  size: 64, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 24),
            Text(
              'Community Chat is a course perk',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Purchase any course to unlock the global community chat feed and '
              'join the conversation.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => context.go('/courses'),
              child: const Text('Explore Courses'),
            ),
          ],
        ),
      ),
    );
  }
}
