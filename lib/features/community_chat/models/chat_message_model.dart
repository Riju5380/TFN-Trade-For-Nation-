/// Data model for the Community Chat feature in TFN (Trade For Nation).
///
/// Mirrors the JSON shapes documented in `docs/COMMUNITY_CHAT_GUIDE.md` — one
/// [ChatMessage] shape serves the REST backlog, the send response, and every
/// realtime event payload (§3.1/§3.2/§11). There is no separate "room"/group
/// concept: every message belongs to the one global feed every eligible user
/// shares (REQUIREMENTS.md §3).
library;

/// One message posted to the global Community Chat feed.
class ChatMessage {
  /// Stable identifier — use as the list key/dedup key when merging the REST
  /// backlog with realtime events, and as the target of a hide/unhide event
  /// or a report.
  final int id;

  /// The numeric id of the user who posted this message — compare against
  /// the current user's id (`GET /user`) to decide bubble alignment and
  /// whether a message can be reported.
  final int userId;

  /// Display name of the user who posted this message.
  final String username;

  /// The message body. May come back with word(s) replaced by asterisks if
  /// it matched an admin-configured "redact" word — the backend gives no
  /// flag for this, so there's nothing to detect/render differently here.
  final String message;

  /// When the message was posted.
  final DateTime createdAt;

  /// Constructs a [ChatMessage].
  const ChatMessage({
    required this.id,
    required this.userId,
    required this.username,
    required this.message,
    required this.createdAt,
  });

  /// Parses a [ChatMessage] from the backend's JSON object shape — identical
  /// whether it came from the REST backlog, a send response, or a realtime
  /// event.
  ///
  /// `docs/COMMUNITY_CHAT_GUIDE.md` §3.2 documents `POST /chat/messages`'s
  /// success response as the bare message object, but the real backend
  /// wraps it one level deeper in a `data` key (a common default for
  /// Laravel's `JsonResource` unless the backend explicitly opts out with
  /// `withoutWrapping()`) — confirmed on-device 20 Aug 2026: the send
  /// itself worked and the message arrived correctly via the realtime echo,
  /// but parsing the direct REST response threw, surfacing as a generic
  /// "Could not send your message" error even though it had, in fact, been
  /// sent. Unwrapping a `data` object here if present, while leaving a bare
  /// object (the backlog's list items, and the realtime payloads, which
  /// don't have this problem) untouched, handles both shapes with one
  /// parser rather than needing the caller to know which endpoint it came
  /// from.
  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final body = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    return ChatMessage(
      id: body['id'] as int,
      userId: body['user_id'] as int,
      username: body['username'] as String,
      message: body['message'] as String,
      createdAt: DateTime.parse(body['created_at'] as String),
    );
  }
}

/// One page of the global feed's cursor-paginated history
/// (`GET /chat/messages`, §3.1) — newest message first.
class ChatBacklogPage {
  /// This page's messages, newest first.
  final List<ChatMessage> messages;

  /// The cursor to pass as `?cursor=` to load the next (older) page, or
  /// `null` once there's nothing older left to load.
  final String? nextCursor;

  /// Constructs a [ChatBacklogPage].
  const ChatBacklogPage({required this.messages, required this.nextCursor});

  /// Parses a [ChatBacklogPage] from `GET /chat/messages`'s
  /// `{data, links, meta}` response shape.
  factory ChatBacklogPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as List<dynamic>;
    final meta = json['meta'] as Map<String, dynamic>;
    return ChatBacklogPage(
      messages: data
          .map((item) => ChatMessage.fromJson(item as Map<String, dynamic>))
          .toList(),
      nextCursor: meta['next_cursor'] as String?,
    );
  }
}

/// One realtime event delivered on the private `community-chat.user.{id}`
/// channel (§11) — sealed so [CommunityChatNotifier] can exhaustively switch
/// on every event shape without a separate discriminator field.
sealed class ChatRealtimeEvent {
  /// Constructs a [ChatRealtimeEvent].
  const ChatRealtimeEvent();
}

/// A `.chat.message.sent` event — someone posted a new message. Prepend
/// [message] to the feed (de-duping by id — the sender's own message also
/// arrives here after already being added from the send response).
class ChatMessageSent extends ChatRealtimeEvent {
  /// The newly-sent message.
  final ChatMessage message;

  /// Constructs a [ChatMessageSent] event.
  const ChatMessageSent(this.message);
}

/// A `.chat.message.hidden` event — an Admin hid a message. The payload is
/// deliberately just the id (§4.3); remove it from the feed.
class ChatMessageHidden extends ChatRealtimeEvent {
  /// The id of the message that was hidden.
  final int id;

  /// Constructs a [ChatMessageHidden] event.
  const ChatMessageHidden(this.id);
}

/// A `.chat.message.unhidden` event — an Admin reversed a hide. The payload
/// is the full message (§4.3, since the backend can't know whether the app
/// removed it entirely or just greyed it out) — restore it into the feed.
class ChatMessageUnhidden extends ChatRealtimeEvent {
  /// The restored message.
  final ChatMessage message;

  /// Constructs a [ChatMessageUnhidden] event.
  const ChatMessageUnhidden(this.message);
}
