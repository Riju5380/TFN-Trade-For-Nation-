/// Community Chat tab — the single global public chat feed.
///
/// Per REQUIREMENTS.md §3 and `docs/COMMUNITY_CHAT_GUIDE.md`: a single global
/// room, gated by one Admin-configurable access rule that applies
/// identically to viewing and sending. Embedded as a bottom-nav tab body —
/// no own AppBar, since the shell's `DynamicTopBar` already renders above
/// it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/community_chat_provider.dart';
import '../widgets/chat_access_denied_view.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input_bar.dart';

/// Displays the global chat feed, or a not-eligible/error/loading state,
/// depending on [CommunityChatState].
class ChatFeedScreen extends ConsumerWidget {
  /// Constructs a [ChatFeedScreen].
  const ChatFeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(communityChatProvider);

    if (state.eligibility == ChatEligibility.unknown && state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.eligibility == ChatEligibility.notEligible) {
      return ChatAccessDeniedView(requirement: state.accessRequirement);
    }

    if (state.loadError != null && state.messages.isEmpty) {
      return AppInlineMessage(
        message: state.loadError!,
        icon: Icons.error_outline_rounded,
        onRetry: () => ref.read(communityChatProvider.notifier).refresh(),
      );
    }

    return const _ActiveFeed();
  }
}

/// Scrollable message feed + composer for an eligible user.
class _ActiveFeed extends ConsumerStatefulWidget {
  const _ActiveFeed();

  @override
  ConsumerState<_ActiveFeed> createState() => _ActiveFeedState();
}

class _ActiveFeedState extends ConsumerState<_ActiveFeed> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  /// Triggers loading an older page once the user scrolls near the end of
  /// the reversed list — visually, near the top, where the oldest-loaded
  /// message currently sits.
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(communityChatProvider.notifier).loadOlder();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(communityChatProvider);
    final currentUserId = ref.watch(authProvider).user?.id;
    final messages = state.messages;

    // Padding keeps the message box above the floating bottom bar.
    return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: Column(
          children: [
            Expanded(
              child: messages.isEmpty
                  ? const Center(child: Text('No messages yet — say hello!'))
                  : ListView.builder(
                      controller: _scrollController,
                      reverse: true,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12.0, vertical: 8.0),
                      itemCount:
                          messages.length + (state.isLoadingOlder ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= messages.length) {
                          return const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                          );
                        }
                        final message = messages[index];
                        return MessageBubble(
                          message: message,
                          isMe: message.userId == currentUserId,
                        );
                      },
                    ),
            ),
            MessageInputBar(
              enabled: !state.isRestricted,
              disabledMessage: state.restrictionMessage,
              errorText: state.sendError,
              isSending: state.isSending,
              onSend: (text) =>
                  ref.read(communityChatProvider.notifier).sendMessage(text),
            ),
          ],
        ));
  }
}
