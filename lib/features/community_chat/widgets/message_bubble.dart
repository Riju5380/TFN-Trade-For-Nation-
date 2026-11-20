/// Widget for the Community Chat feature.
///
/// Renders one [ChatMessage] with sender name, timestamp, and text. A
/// long-press on any message that isn't the current user's own opens a
/// report sheet (§3.3) — the current user's own messages can't be reported
/// (the backend rejects that with a 422 anyway, but there's no reason to
/// invite the tap).
library;

import 'package:flutter/material.dart';
import '../models/chat_message_model.dart';
import 'report_message_sheet.dart';

/// Displays a single chat message as a bubble with sender + timestamp.
class MessageBubble extends StatelessWidget {
  /// The message to display.
  final ChatMessage message;

  /// Whether [message] was posted by the current user — controls bubble
  /// alignment/color and whether long-press offers a report action.
  final bool isMe;

  /// Constructs a [MessageBubble] for the given [message].
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
  });

  /// Formats [timestamp] as a compact "HH:MM" 24-hour clock string.
  String _formatTime(DateTime timestamp) {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: isMe
            ? null
            : () => showModalBottomSheet<void>(
                  context: context,
                  // Open above the floating bottom nav bar (root navigator)
                  // instead of inside the Chat tab, where the bar would
                  // cover the sheet's lower edge.
                  useRootNavigator: true,
                  builder: (context) =>
                      ReportMessageSheet(messageId: message.id),
                ),
        child: Container(
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75),
          margin: const EdgeInsets.symmetric(vertical: 4.0),
          padding:
              const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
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
                message.username,
                style: theme.textTheme.labelMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text(message.message, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text(
                _formatTime(message.createdAt),
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
