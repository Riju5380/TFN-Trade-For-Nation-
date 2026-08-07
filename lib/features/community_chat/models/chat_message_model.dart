/// Data model for the Community Chat feature in TFN (Trade For Nation).
///
/// Defines [ChatMessage], one post in the single global chat feed — see
/// REQUIREMENTS.md §3. There is no separate "room"/group concept: every
/// message belongs to the one global feed every eligible user shares.
library;

/// Represents one message posted to the global Community Chat feed.
class ChatMessage {
  /// Unique identifier for the message.
  final String id;

  /// Display name of the user who posted this message.
  final String senderName;

  /// The message body. Text-only for now — REQUIREMENTS.md §3 explicitly
  /// excludes images, stickers, and video attachments.
  final String text;

  /// When the message was posted.
  final DateTime timestamp;

  /// Constructs a [ChatMessage].
  const ChatMessage({
    required this.id,
    required this.senderName,
    required this.text,
    required this.timestamp,
  });
}
