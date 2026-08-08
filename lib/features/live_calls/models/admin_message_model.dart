/// Data model for the Live Calls feature in TFN (Trade For Nation).
///
/// Defines [AdminMessage], one message an admin has posted to the Live
/// Calls feed. Per REQUIREMENTS.md §5a, the feature pivoted from a
/// phone-dial-categories UI to a simple admin-broadcast message board:
/// admin posts a header + short description, and it's shown to approved
/// users along with when it was published.
library;

/// Represents one admin-posted message shown in the Live Calls feed.
///
/// Per REQUIREMENTS.md §5a, all fields are admin-managed on the backend —
/// this model just carries whatever the admin has currently posted. Phase 1
/// uses dummy values from `mock_data/`.
class AdminMessage {
  /// Unique identifier for the message.
  final String id;

  /// Short title the admin gave this message (e.g. "Market Update").
  final String header;

  /// The message body — a small block of descriptive text.
  final String description;

  /// When the admin published this message.
  final DateTime publishedAt;

  /// Constructs an [AdminMessage].
  const AdminMessage({
    required this.id,
    required this.header,
    required this.description,
    required this.publishedAt,
  });
}
