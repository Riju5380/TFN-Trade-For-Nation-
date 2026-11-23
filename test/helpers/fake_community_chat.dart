/// Test doubles for the Community Chat feature — no real network/socket
/// touched by any widget test that uses these.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/features/community_chat/models/chat_message_model.dart';
import 'package:tfn/features/community_chat/repository/community_chat_repository.dart';

/// Canned messages returned by [FakeCommunityChatRepository]'s happy-path
/// first page, newest first.
final testChatMessages = [
  ChatMessage(
    id: 2,
    userId: 8,
    username: 'Pratap21',
    message: 'Anyone else watching the banking index?',
    createdAt: DateTime(2026, 8, 18, 9, 6),
  ),
  ChatMessage(
    id: 1,
    userId: 9,
    username: 'Ananya R.',
    message: 'Morning all!',
    createdAt: DateTime(2026, 8, 18, 9, 0),
  ),
];

/// An older page [FakeCommunityChatRepository] serves when [loadOlder]
/// (via `fetchBacklog`) is called with the fake's canned [olderCursor].
final testOlderChatMessages = [
  ChatMessage(
    id: 0,
    userId: 9,
    username: 'Ananya R.',
    message: 'Good morning!',
    createdAt: DateTime(2026, 8, 18, 8, 55),
  ),
];

/// In-memory [CommunityChatRepository] fake. Defaults to a happy path — set
/// the `*Error` fields to make a call throw instead. The realtime stream and
/// connection status are test-controlled via [emitEvent]/[setConnected];
/// nothing arrives on either unless a test explicitly pushes something.
class FakeCommunityChatRepository implements CommunityChatRepository {
  /// Set to make [fetchBacklog]'s first page (no cursor) throw instead of
  /// succeeding.
  Exception? fetchBacklogError;

  /// Messages returned by [fetchBacklog]'s first page (no cursor).
  List<ChatMessage> messages = testChatMessages;

  /// Messages returned by [fetchBacklog] when called with [olderCursor].
  List<ChatMessage> olderMessages = testOlderChatMessages;

  /// The cursor the first page reports as `nextCursor` — set to `null` to
  /// simulate there being no older history.
  String? olderCursor = 'cursor-1';

  /// Set to make [sendMessage] throw instead of succeeding.
  Exception? sendMessageError;

  /// When true, [sendMessage] pushes the new message as a realtime event
  /// BEFORE returning its response (what the live server does).
  bool echoBeforeResponse = false;

  /// Set to make [reportMessage] throw instead of succeeding.
  Exception? reportMessageError;

  /// The id a successful [sendMessage] assigns to the next message.
  int nextId = 100;

  /// The `{userId, username}` a successful [sendMessage] attributes the new
  /// message to — defaults to `test/helpers/fake_auth.dart`'s `testUser`.
  int sendingUserId = 1;

  /// See [sendingUserId].
  String sendingUsername = 'Priya Singh';

  final _eventController = StreamController<ChatRealtimeEvent>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  /// Pushes [event] onto every active [listenForEvents] stream, simulating
  /// a realtime event.
  void emitEvent(ChatRealtimeEvent event) => _eventController.add(event);

  /// Simulates the realtime socket connecting/disconnecting, so a test can
  /// exercise [CommunityChatNotifier]'s polling fallback without a real
  /// socket.
  void setConnected(bool connected) => _connectionController.add(connected);

  @override
  Future<ChatBacklogPage> fetchBacklog({
    required String token,
    String? cursor,
  }) async {
    if (cursor == null) {
      if (fetchBacklogError != null) throw fetchBacklogError!;
      return ChatBacklogPage(messages: messages, nextCursor: olderCursor);
    }
    if (cursor == olderCursor) {
      return ChatBacklogPage(messages: olderMessages, nextCursor: null);
    }
    return const ChatBacklogPage(messages: [], nextCursor: null);
  }

  @override
  Future<ChatMessage> sendMessage(
    String message, {
    required String token,
  }) async {
    if (sendMessageError != null) throw sendMessageError!;
    final sent = ChatMessage(
      id: nextId++,
      userId: sendingUserId,
      username: sendingUsername,
      message: message,
      createdAt: DateTime(2026, 8, 18, 9, 30),
    );
    messages = [sent, ...messages];
    if (echoBeforeResponse) {
      // The real server publishes the realtime event while handling the
      // request, so the push can reach the app BEFORE the HTTP response does.
      _eventController.add(ChatMessageSent(sent));
      await Future<void>.delayed(Duration.zero);
    }
    return sent;
  }

  @override
  Future<void> reportMessage(
    int messageId,
    String reason, {
    required String token,
  }) async {
    if (reportMessageError != null) throw reportMessageError!;
  }

  @override
  Stream<ChatRealtimeEvent> listenForEvents({
    required int userId,
    required String token,
  }) =>
      _eventController.stream;

  @override
  Stream<bool> get connectionStatus => _connectionController.stream;
}

/// Provider overrides for a test that should see [repository]'s canned
/// Community Chat data — combine with `loggedInAuthOverrides()` from
/// `fake_auth.dart` so a session token + user id exist (the provider needs
/// both before it fetches anything). Every test that pumps the full
/// `TfnApp` while logged in needs this override too, even if it never visits
/// the Chat tab — the shell's `IndexedStack` mounts every tab's screen (and
/// therefore [communityChatProvider]) up front.
List<Override> communityChatOverrides(
    {FakeCommunityChatRepository? repository}) {
  return [
    communityChatRepositoryProvider
        .overrideWithValue(repository ?? FakeCommunityChatRepository()),
  ];
}
