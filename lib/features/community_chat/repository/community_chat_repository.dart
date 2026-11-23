/// Repository layer for the Community Chat feature.
///
/// Per ARCHITECTURE.md, the `repository/` layer is the only place that talks
/// to the backend/API — screens and providers go through
/// [CommunityChatRepository] and never call [ApiClient] directly. Like
/// `live_calls/repository/`, this one also owns the realtime half
/// (`BACKEND_API_STATUS.md` §11) via [ReverbSocketService]. It
/// additionally normalizes a few backend quirks that have no structured
/// error code of their own — see the three exceptions below — so that
/// quirk-handling lives in exactly one place instead of being repeated in
/// the provider.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/realtime/reverb_socket_service.dart';
import '../models/chat_message_model.dart';

/// The fixed message text the backend uses for both the view- and
/// send-access-rule `403` (§3.1/§3.2.A) — the only signal available to tell
/// this case apart from a muted/banned `403`, since neither carries a
/// structured error code.
const _accessRuleMessagePrefix = 'You do not currently meet the requirements';

/// Which specific rule is currently gating the room, per the `403`'s
/// `required` field (added 21 Aug 2026, `COMMUNITY_CHAT_APP_DEV_GUIDE.md`
/// §3.1's table). `required` is never `"all"` in practice — that value
/// means everyone qualifies, so it can never be the reason for a `403`.
enum ChatAccessRequirement {
  /// Needs an active **paid** course purchase (free/comped enrollments
  /// don't count) — show only "Explore Courses".
  course,

  /// Needs an active Paper Trading subscription — show only "Subscribe to
  /// Paper Trading".
  paperTrading,

  /// Needs **either** one — show both buttons.
  paperTradingOrCourse,

  /// Needs **both** — show both buttons, and say both are required.
  courseAndPaperTrading,
}

/// Parses the `403`'s `required` field into a [ChatAccessRequirement], or
/// `null` if it's missing or an unrecognized value. Per the guide's own
/// instruction, an unrecognized value must NOT crash — it's treated the
/// same as `null`, falling back to the safe "show both buttons" UI that
/// was already used before this field existed.
ChatAccessRequirement? _accessRequirementFromJson(dynamic value) {
  switch (value) {
    case 'course':
      return ChatAccessRequirement.course;
    case 'paper_trading':
      return ChatAccessRequirement.paperTrading;
    case 'paper_trading_or_course':
      return ChatAccessRequirement.paperTradingOrCourse;
    case 'course_and_paper_trading':
      return ChatAccessRequirement.courseAndPaperTrading;
    default:
      return null;
  }
}

/// Thrown when the Admin-configured access rule currently excludes this user
/// from the room — applies identically to viewing (`GET /chat/messages`)
/// and sending (`POST /chat/messages`), per §3.1/§3.2.A.
class ChatAccessDeniedException implements Exception {
  /// Which specific rule is active, if the `403` named one (added 21 Aug
  /// 2026) — `null` if the backend didn't include `required`, or sent an
  /// unrecognized value.
  final ChatAccessRequirement? requirement;

  /// Constructs a [ChatAccessDeniedException].
  const ChatAccessDeniedException([this.requirement]);
}

/// Thrown when a send is rejected because the user is currently muted or
/// banned (§3.2.B) — [message] is the server's exact text (which
/// distinguishes muted vs. banned and includes an expiry or "permanently"),
/// shown verbatim rather than parsed, per the guide's own guidance.
class ChatRestrictedException implements Exception {
  /// The server's verbatim restriction message.
  final String message;

  /// Constructs a [ChatRestrictedException].
  const ChatRestrictedException(this.message);
}

/// Thrown when a send is rejected because it matched an admin-configured
/// "block" word (§3.2.C) — the message was never saved or broadcast.
class ChatBlockedContentException implements Exception {
  /// The server's verbatim rejection message.
  final String message;

  /// Constructs a [ChatBlockedContentException].
  const ChatBlockedContentException(this.message);
}

/// Everything the Community Chat screen needs from the backend.
abstract class CommunityChatRepository {
  /// `GET /chat/messages` (§3.1) — one page of the room's history, newest
  /// first. Pass [cursor] (from a previous page's `nextCursor`) to load
  /// older messages; omit it for the first page. Throws
  /// [ChatAccessDeniedException] if the current user isn't eligible to view.
  Future<ChatBacklogPage> fetchBacklog({
    required String token,
    String? cursor,
  });

  /// `POST /chat/messages` (§3.2) — sends [message] and returns it echoed
  /// back (possibly redacted). Throws [ChatAccessDeniedException],
  /// [ChatRestrictedException], or [ChatBlockedContentException] for the
  /// three non-field-validation rejection cases; a field-validation failure
  /// (empty/too-long) surfaces as a plain [ApiException] with `fieldErrors`.
  Future<ChatMessage> sendMessage(String message, {required String token});

  /// `POST /chat/messages/{id}/report` (§3.3) — reports [messageId] with
  /// [reason]. The three rejection cases (system account, own message,
  /// duplicate report) surface as a plain [ApiException] with no
  /// `fieldErrors` — read `.message` directly.
  Future<void> reportMessage(
    int messageId,
    String reason, {
    required String token,
  });

  /// Subscribes to this user's private Reverb channel and streams every
  /// chat event delivered while connected (§11). [userId] is the current
  /// user's numeric id; [token] authenticates the subscription via
  /// `POST /broadcasting/auth`.
  Stream<ChatRealtimeEvent> listenForEvents({
    required int userId,
    required String token,
  });

  /// Emits `true`/`false` as the realtime socket connects/disconnects —
  /// drives a polling fallback, same as Live Calls.
  Stream<bool> get connectionStatus;
}

/// The realtime events on the chat channel `private-community-chat.user.{userId}`:
/// a message was posted, hidden by an admin, or un-hidden again.
///
/// They are bound under their PLAIN names. The docs write them with a leading
/// dot (`.chat.message.sent`), but that dot is only a Laravel Echo
/// (JavaScript) convention — Echo strips it before binding. A plain
/// Pusher-protocol client like ours binds the string exactly as given, so a
/// dotted name matches nothing and the event is silently never received.
const String chatMessageSentEvent = 'chat.message.sent';

/// An admin hid a message (payload: the message id).
const String chatMessageHiddenEvent = 'chat.message.hidden';

/// An admin reversed a hide (payload: the full message again).
const String chatMessageUnhiddenEvent = 'chat.message.unhidden';

/// Real [CommunityChatRepository] implementation, calling the backend via
/// [ApiClient] for REST calls and [ReverbSocketService] for realtime.
class ApiCommunityChatRepository implements CommunityChatRepository {
  final ApiClient _client;
  final ReverbSocketService _socket;

  /// Constructs an [ApiCommunityChatRepository].
  ApiCommunityChatRepository(this._client, this._socket);

  @override
  Future<ChatBacklogPage> fetchBacklog({
    required String token,
    String? cursor,
  }) async {
    try {
      final json = await _client.get(
        '/chat/messages',
        query: cursor == null ? null : {'cursor': cursor},
        token: token,
      );
      return ChatBacklogPage.fromJson(json);
    } on ApiException catch (e) {
      if (e.statusCode == 403) {
        throw ChatAccessDeniedException(
            _accessRequirementFromJson(e.body['required']));
      }
      rethrow;
    }
  }

  @override
  Future<ChatMessage> sendMessage(
    String message, {
    required String token,
  }) async {
    try {
      final json = await _client.post(
        '/chat/messages',
        body: {'message': message},
        token: token,
      );
      return ChatMessage.fromJson(json);
    } on ApiException catch (e) {
      if (e.statusCode == 403) {
        if (e.message.startsWith(_accessRuleMessagePrefix)) {
          throw ChatAccessDeniedException(
              _accessRequirementFromJson(e.body['required']));
        }
        throw ChatRestrictedException(e.message);
      }
      if (e.statusCode == 422 && e.fieldErrors.isEmpty) {
        throw ChatBlockedContentException(e.message);
      }
      rethrow;
    }
  }

  @override
  Future<void> reportMessage(
    int messageId,
    String reason, {
    required String token,
  }) {
    return _client.post(
      '/chat/messages/$messageId/report',
      body: {'reason': reason},
      token: token,
    );
  }

  @override
  Stream<ChatRealtimeEvent> listenForEvents({
    required int userId,
    required String token,
  }) {
    final channelName = 'community-chat.user.$userId';
    final controller = StreamController<ChatRealtimeEvent>.broadcast();

    final sentSubscription = _socket
        .listenToPrivateChannel(
          channelName: channelName,
          eventName: chatMessageSentEvent,
          token: token,
        )
        .listen((json) =>
            controller.add(ChatMessageSent(ChatMessage.fromJson(json))));
    final hiddenSubscription = _socket
        .listenToPrivateChannel(
          channelName: channelName,
          eventName: chatMessageHiddenEvent,
          token: token,
        )
        .listen((json) => controller.add(ChatMessageHidden(json['id'] as int)));
    final unhiddenSubscription = _socket
        .listenToPrivateChannel(
          channelName: channelName,
          eventName: chatMessageUnhiddenEvent,
          token: token,
        )
        .listen((json) =>
            controller.add(ChatMessageUnhidden(ChatMessage.fromJson(json))));

    controller.onCancel = () {
      sentSubscription.cancel();
      hiddenSubscription.cancel();
      unhiddenSubscription.cancel();
    };
    return controller.stream;
  }

  @override
  Stream<bool> get connectionStatus => _socket.connectionStatus;
}

/// Provider exposing the [CommunityChatRepository] the app should use.
///
/// Overridden with a fake in widget tests so they don't hit the real
/// network/socket — see `test/helpers/fake_community_chat.dart`.
final communityChatRepositoryProvider =
    Provider<CommunityChatRepository>((ref) {
  return ApiCommunityChatRepository(
    ref.watch(apiClientProvider),
    ref.watch(reverbSocketServiceProvider),
  );
});
