/// Riverpod providers for the Community Chat feature.
///
/// Exposes the global message feed and the current user's access state.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../mock_data/chat_messages.dart';
import '../models/chat_message_model.dart';

/// The current user's access state for the global Community Chat feed.
///
/// Per REQUIREMENTS.md §3, only users who've purchased a course can post/
/// view the live chat; admin can additionally block a specific user's
/// access outright.
enum ChatAccess {
  /// No course purchase yet — sees an "unlock with a course purchase" prompt.
  locked,

  /// Admin has blocked this user's access to the chat.
  blocked,

  /// Full read/post access to the global feed.
  active,
}

/// Whether/how the current user can access Community Chat.
///
/// Real access depends on course-purchase status (Phase 3 logic) and
/// admin block/unblock actions (backend-side, no ETA yet) — neither exists
/// in the app yet, so Phase 1 models this as a plain toggle defaulting to
/// [ChatAccess.locked]. This lets [ChatFeedScreen] demonstrate all three
/// states without real backend data.
final chatAccessProvider =
    StateProvider<ChatAccess>((ref) => ChatAccess.locked);

/// Holds the global chat feed's messages.
///
/// Phase 1 only appends new messages to local in-memory state when the user
/// taps Send — this simulates the client-side effect of what REQUIREMENTS.md
/// §3 describes as "a simple form submission" until the real backend +
/// short-interval polling exists (see ARCHITECTURE.md's Community Chat
/// exception note).
class ChatMessagesNotifier extends StateNotifier<List<ChatMessage>> {
  /// Seeds the feed with mock messages.
  ChatMessagesNotifier() : super(List.of(mockChatMessages));

  /// Appends a new message posted by "you" to the end of the feed.
  void postMessage(String text) {
    state = [
      ...state,
      ChatMessage(
        id: 'chat_local_${state.length}',
        senderName: 'You',
        text: text,
        timestamp: DateTime.now(),
      ),
    ];
  }
}

/// Provider exposing the global Community Chat feed and its post action.
final chatMessagesProvider =
    StateNotifierProvider<ChatMessagesNotifier, List<ChatMessage>>((ref) {
  return ChatMessagesNotifier();
});
