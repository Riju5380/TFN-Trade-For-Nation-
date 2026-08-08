/// Widget for the Community Chat feature.
///
/// Renders one [ChatMessage] with sender name, timestamp, and text — visible
/// to everyone with chat access, per REQUIREMENTS.md §3.
library;

import 'package:flutter/material.dart';
import '../models/chat_message_model.dart';

/// Displays a single chat message as a bubble with sender + timestamp.
class MessageBubble extends StatelessWidget {
  /// The message to display.
  final ChatMessage message;

  /// Constructs a [MessageBubble] for the given [message].
  const MessageBubble({super.key, required this.message});

  /// Formats [timestamp] as a compact "HH:MM" 24-hour clock string.
  String _formatTime(DateTime timestamp) {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMe = message.senderName == 'You';

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        margin: const EdgeInsets.symmetric(vertical: 4.0),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: isMe
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.senderName,
              style: theme.textTheme.labelMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(message.text, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(
              _formatTime(message.timestamp),
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
