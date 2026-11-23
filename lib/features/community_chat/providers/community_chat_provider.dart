/// Riverpod provider for the Community Chat feature.
///
/// Replaces the Phase 1 static mock feed with a real backend-backed one: a
/// REST fetch for each page of history (`GET /chat/messages`), a live socket
/// subscription for sent/hidden/unhidden events, and a polling fallback
/// while the socket is down — the same shape `live_calls_provider.dart`
/// uses, per ARCHITECTURE.md. The access rule
/// (`BACKEND_API_STATUS.md` §10) gates both viewing and sending
/// identically, so [ChatEligibility.notEligible] blocks the realtime
/// subscription entirely, not just the send button.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/chat_message_model.dart';
import '../repository/community_chat_repository.dart';

/// Whether the current user currently qualifies for the room, per the
/// Admin-configured access rule.
enum ChatEligibility {
  /// Not yet checked.
  unknown,

  /// The rule currently allows this user to view and send.
  eligible,

  /// The rule currently excludes this user from viewing or sending at all.
  notEligible,
}

/// The Community Chat feed's current state.
class CommunityChatState {
  /// Messages loaded so far, newest first.
  final List<ChatMessage> messages;

  /// True while the first page is loading.
  final bool isLoading;

  /// True while an older page is loading (triggered by scrolling near the
  /// end of the reversed list).
  final bool isLoadingOlder;

  /// Cursor for the next (older) page, or `null` once there's nothing older
  /// left to load — also `null` before the first page has loaded.
  final String? nextCursor;

  /// The most recent first-page fetch error message, or `null`.
  final String? loadError;

  /// Whether the current user currently qualifies for the room.
  final ChatEligibility eligibility;

  /// Which specific rule is gating the room, when [eligibility] is
  /// [ChatEligibility.notEligible] and the `403` named one (§3.1's
  /// `required` field, added 21 Aug 2026) — `null` if not yet known, or if
  /// the backend didn't name one, so the UI falls back to a generic
  /// "show both options" message.
  final ChatAccessRequirement? accessRequirement;

  /// True while a send is in flight — disables the input bar so a user
  /// can't double-submit.
  final bool isSending;

  /// A transient send failure (blocked-word or field-validation) to show
  /// once — the typed text is kept so the user can edit and retry.
  final String? sendError;

  /// True once a mute/ban `403` has been seen on a send attempt — the input
  /// stays disabled for the rest of the session, since there's no
  /// client-side way to know when a mute expires.
  final bool isRestricted;

  /// The server's verbatim restriction message, shown while [isRestricted].
  final String? restrictionMessage;

  /// Constructs a [CommunityChatState].
  const CommunityChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isLoadingOlder = false,
    this.nextCursor,
    this.loadError,
    this.eligibility = ChatEligibility.unknown,
    this.accessRequirement,
    this.isSending = false,
    this.sendError,
    this.isRestricted = false,
    this.restrictionMessage,
  });

  /// Copies this state, replacing only the fields passed in. Pass
  /// [clearNextCursor]/[clearLoadError]/[clearSendError] `true` to
  /// explicitly reset those fields to `null`.
  CommunityChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    bool? isLoadingOlder,
    String? nextCursor,
    bool clearNextCursor = false,
    String? loadError,
    bool clearLoadError = false,
    ChatEligibility? eligibility,
    ChatAccessRequirement? accessRequirement,
    bool clearAccessRequirement = false,
    bool? isSending,
    String? sendError,
    bool clearSendError = false,
    bool? isRestricted,
    String? restrictionMessage,
  }) {
    return CommunityChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      loadError: clearLoadError ? null : (loadError ?? this.loadError),
      eligibility: eligibility ?? this.eligibility,
      accessRequirement: clearAccessRequirement
          ? null
          : (accessRequirement ?? this.accessRequirement),
      isSending: isSending ?? this.isSending,
      sendError: clearSendError ? null : (sendError ?? this.sendError),
      isRestricted: isRestricted ?? this.isRestricted,
      restrictionMessage: restrictionMessage ?? this.restrictionMessage,
    );
  }
}

/// [StateNotifier] managing [CommunityChatState] — the Chat screen watches
/// this instead of calling [CommunityChatRepository] directly.
class CommunityChatNotifier extends StateNotifier<CommunityChatState> {
  final CommunityChatRepository _repository;
  final Ref _ref;
  StreamSubscription<ChatRealtimeEvent>? _eventSubscription;
  StreamSubscription<bool>? _connectionSubscription;

  /// Non-null while the socket is down and we're polling the first page on
  /// a timer as a fallback — `null` whenever the socket is connected.
  Timer? _pollTimer;

  /// Constructs a [CommunityChatNotifier] and immediately loads the first
  /// page, then opens the realtime socket if eligible.
  CommunityChatNotifier(this._repository, this._ref)
      : super(const CommunityChatState()) {
    _loadAndConnect();
  }

  Future<void> _loadAndConnect() async {
    final auth = _ref.read(authProvider);
    final token = auth.token;
    final userId = auth.user?.id;
    if (token == null || userId == null) return;

    final eligible = await _fetchFirstPage(token);
    if (eligible) _subscribeRealtime(userId: userId, token: token);
  }

  /// Fetches the first page, updating [CommunityChatState.eligibility]/
  /// [CommunityChatState.messages]/[CommunityChatState.nextCursor]. Returns
  /// whether the user is currently eligible — callers use this to decide
  /// whether to (re)subscribe to the realtime channel, per §4.4's "stop
  /// here" guidance for a `403`.
  Future<bool> _fetchFirstPage(String token) async {
    state = state.copyWith(isLoading: true, clearLoadError: true);
    try {
      final page = await _repository.fetchBacklog(token: token);
      state = state.copyWith(
        messages: page.messages,
        nextCursor: page.nextCursor,
        clearNextCursor: page.nextCursor == null,
        eligibility: ChatEligibility.eligible,
      );
      return true;
    } on ChatAccessDeniedException catch (e) {
      state = state.copyWith(
        eligibility: ChatEligibility.notEligible,
        accessRequirement: e.requirement,
        clearAccessRequirement: e.requirement == null,
      );
      _cancelRealtime();
      return false;
    } on ApiException catch (e) {
      state = state.copyWith(loadError: e.message);
      return false;
    } catch (e) {
      // Anything else — a response shape we didn't anticipate, a decode
      // failure, a dropped connection mid-request — must still surface as
      // a retryable error. Without this, `isLoading` would stay `true`
      // forever (nothing below `finally` would ever run) and the screen
      // would be stuck on a spinner with no way out except restarting the
      // app, since release builds don't surface an uncaught async error
      // anywhere the user (or us, via logcat) can see it.
      state = state.copyWith(
        loadError: 'Could not load the chat. Please try again.',
      );
      return false;
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  /// Loads the next (older) page, appending it to the end of
  /// [CommunityChatState.messages]. No-op if there's nothing older left, or
  /// a page is already loading.
  Future<void> loadOlder() async {
    final cursor = state.nextCursor;
    if (cursor == null || state.isLoadingOlder) return;
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoadingOlder: true);
    try {
      final page = await _repository.fetchBacklog(token: token, cursor: cursor);
      final knownIds = state.messages.map((m) => m.id).toSet();
      final fresh = page.messages.where((m) => !knownIds.contains(m.id));
      state = state.copyWith(
        messages: [...state.messages, ...fresh],
        nextCursor: page.nextCursor,
        clearNextCursor: page.nextCursor == null,
      );
    } catch (e) {
      // An older-page failure (including an unanticipated exception, not
      // just an ApiException) isn't worth surfacing as a full loadError —
      // the feed itself is still fine. Just stop the spinner so the user
      // can try scrolling again, via the `finally` below.
    } finally {
      state = state.copyWith(isLoadingOlder: false);
    }
  }

  /// Listens for chat events and reacts per §11: prepend a sent message
  /// (de-duped by id, since the sender's own message also echoes back here —
  /// either before or after [sendMessage]'s response, which also de-dupes), remove a
  /// hidden message by id, restore an unhidden one at the correct sorted
  /// position. Also listens to [CommunityChatRepository.connectionStatus] to
  /// drive the polling fallback and to re-check eligibility on reconnect.
  void _subscribeRealtime({required int userId, required String token}) {
    _eventSubscription?.cancel();
    _eventSubscription =
        _repository.listenForEvents(userId: userId, token: token).listen(
      (event) {
        switch (event) {
          case ChatMessageSent(message: final message):
            if (state.messages.any((m) => m.id == message.id)) return;
            state = state.copyWith(messages: [message, ...state.messages]);
          case ChatMessageHidden(id: final id):
            state = state.copyWith(
              messages: state.messages.where((m) => m.id != id).toList(),
            );
          case ChatMessageUnhidden(message: final message):
            if (state.messages.any((m) => m.id == message.id)) return;
            final merged = [...state.messages, message]
              ..sort((a, b) => b.id.compareTo(a.id));
            state = state.copyWith(messages: merged);
        }
      },
    );

    _connectionSubscription?.cancel();
    _connectionSubscription = _repository.connectionStatus.listen((connected) {
      if (connected) {
        _stopPolling(refetch: token);
      } else {
        _startPolling(token);
      }
    });
  }

  /// Starts polling the first page every 60s while the socket is down — no
  /// realtime "replay missed events" feature exists, same as Live Calls.
  void _startPolling(String token) {
    _pollTimer ??= Timer.periodic(
      const Duration(seconds: 60),
      (_) => _fetchFirstPage(token),
    );
  }

  /// Stops the polling fallback. If it was actually running, re-checks the
  /// first page once first — this doubles as the eligibility recheck §4.4
  /// calls for on reconnect: if it now comes back a
  /// [ChatAccessDeniedException], [_fetchFirstPage] already cancels the
  /// realtime subscription for us.
  void _stopPolling({required String refetch}) {
    if (_pollTimer == null) return;
    _pollTimer?.cancel();
    _pollTimer = null;
    _fetchFirstPage(refetch);
  }

  /// Cancels the realtime event/connection subscriptions and stops polling —
  /// called once the user is found to be ineligible, since none of that
  /// should keep running against a channel that will never receive anything.
  void _cancelRealtime() {
    _eventSubscription?.cancel();
    _connectionSubscription?.cancel();
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Re-fetches the first page — used for pull-to-refresh/retry.
  Future<void> refresh() async {
    final token = _ref.read(authProvider).token;
    if (token != null) await _fetchFirstPage(token);
  }

  /// Sends [text]. Returns `true` on success (the input bar should clear
  /// itself) or `false` on any rejection (the input bar should keep the
  /// text so the user can edit and retry) — except a
  /// [ChatAccessDeniedException], which flips the whole screen to the
  /// not-eligible state rather than something the input bar shows inline.
  Future<bool> sendMessage(String text) async {
    final token = _ref.read(authProvider).token;
    if (token == null) return false;

    state = state.copyWith(isSending: true, clearSendError: true);
    try {
      final sent = await _repository.sendMessage(text, token: token);
      // Add it only if the realtime event has not already: the server
      // publishes the push while handling this very request, so it usually
      // reaches the app BEFORE this response does. Adding unconditionally
      // showed every message the user sent twice.
      if (!state.messages.any((m) => m.id == sent.id)) {
        state = state.copyWith(messages: [sent, ...state.messages]);
      }
      return true;
    } on ChatAccessDeniedException catch (e) {
      state = state.copyWith(
        eligibility: ChatEligibility.notEligible,
        accessRequirement: e.requirement,
        clearAccessRequirement: e.requirement == null,
      );
      _cancelRealtime();
      return false;
    } on ChatRestrictedException catch (e) {
      state = state.copyWith(isRestricted: true, restrictionMessage: e.message);
      return false;
    } on ChatBlockedContentException catch (e) {
      state = state.copyWith(sendError: e.message);
      return false;
    } on ApiException catch (e) {
      state =
          state.copyWith(sendError: e.firstErrorFor('message') ?? e.message);
      return false;
    } catch (e) {
      // Anything else — a response shape we didn't anticipate, a decode
      // failure, a dropped connection mid-request — must still surface as
      // a retryable error and, critically, still return `false` so the
      // input bar keeps the typed text. Without this `catch`, an
      // unanticipated exception here would leave `isSending` stuck `true`
      // forever (the `finally` below is what actually guarantees the
      // reset, but only a `catch` stops the exception from propagating
      // past this method uncaught) — which is exactly the "message won't
      // clear, send button stays grey until I restart the app" bug this
      // fixes: release builds don't surface an uncaught async error
      // anywhere visible, so it looked like nothing happened at all.
      state = state.copyWith(
        sendError: 'Could not send your message. Please try again.',
      );
      return false;
    } finally {
      state = state.copyWith(isSending: false);
    }
  }

  /// Reports [messageId] with [reason] (§3.3). Throws on failure (system
  /// account, own message, duplicate) so the caller — the report dialog —
  /// can show its own feedback; not routed through [CommunityChatState]
  /// since it's a one-off dialog action, not something the whole screen
  /// reacts to.
  Future<void> reportMessage(int messageId, String reason) {
    final token = _ref.read(authProvider).token;
    if (token == null) {
      throw const ApiException(statusCode: 401, message: 'Unauthenticated.');
    }
    return _repository.reportMessage(messageId, reason, token: token);
  }

  @override
  void dispose() {
    _cancelRealtime();
    super.dispose();
  }
}

/// Provider exposing the Community Chat feed's [CommunityChatState] and
/// [CommunityChatNotifier].
final communityChatProvider =
    StateNotifierProvider<CommunityChatNotifier, CommunityChatState>((ref) {
  return CommunityChatNotifier(ref.watch(communityChatRepositoryProvider), ref);
});
