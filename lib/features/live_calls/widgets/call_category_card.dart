/// Card widget for the Live Calls feature.
///
/// Shows one [CallCategory]'s name with a Call button that opens the
/// device's native dialer, pre-filled with that category's number.
library;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/call_category_model.dart';

/// Displays a single Live Calls category as a card with a "Call" button.
///
/// Per REQUIREMENTS.md §5a, tapping "Call" only opens the phone's dialer
/// pre-filled with the number — it does NOT place the call automatically.
class CallCategoryCard extends StatelessWidget {
  /// The category this card represents.
  final CallCategory category;

  /// Constructs a [CallCategoryCard] for the given [category].
  const CallCategoryCard({super.key, required this.category});

  /// Opens the native phone dialer pre-filled with [phoneNumber].
  ///
  /// Uses the `tel:` URI scheme, which every platform dialer recognizes.
  /// This only opens the dialer — the user still has to tap "call"
  /// themselves, matching standard phone-permission behavior.
  Future<void> _openDialer(String phoneNumber) async {
    final uri = Uri(scheme: 'tel', path: phoneNumber);
    await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(Icons.call_rounded, color: theme.colorScheme.onPrimaryContainer),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    category.phoneNumber,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => _openDialer(category.phoneNumber),
              icon: const Icon(Icons.call_rounded, size: 18),
              label: const Text('Call'),
            ),
          ],
        ),
      ),
    );
  }
}
