/// Card widget for the Live Calls feature.
///
/// Shows one [AdminMessage]'s header, description, and published time.
library;

import 'package:flutter/material.dart';
import '../models/admin_message_model.dart';

/// Displays a single admin-posted [AdminMessage] as a card.
///
/// Per REQUIREMENTS.md §5a, the card is read-only — there's no action to
/// take on a message, just the header, description, and when it was posted.
class AdminMessageCard extends StatelessWidget {
  /// The message this card represents.
  final AdminMessage message;

  /// Constructs an [AdminMessageCard] for the given [message].

  const AdminMessageCard({super.key, required this.message});

  /// Month abbreviations for [_formatPublishedAt] — no `intl` dependency
  /// exists in this project (see `message_bubble.dart`'s manual `HH:MM`
  /// formatter for the same convention), so this stays a small manual
  /// lookup rather than pulling in a new package for one date string.
  static const _monthAbbreviations = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Formats [publishedAt] as e.g. "Aug 8, 14:30" — date plus a zero-padded
  /// 24-hour time, since unlike a live chat feed these messages can be
  /// hours or days old.
  String _formatPublishedAt(DateTime publishedAt) {
    final month = _monthAbbreviations[publishedAt.month - 1];
    final hour = publishedAt.hour.toString().padLeft(2, '0');
    final minute = publishedAt.minute.toString().padLeft(2, '0');
    return '$month ${publishedAt.day}, $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.header,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message.description,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Text(
              _formatPublishedAt(message.publishedAt),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
