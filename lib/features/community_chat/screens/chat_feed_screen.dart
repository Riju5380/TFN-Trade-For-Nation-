/// Community Chat tab — the single global public chat feed.
///
/// Per REQUIREMENTS.md §3: NOT private, invite-based groups — a single
/// global room every eligible user posts into and sees the same feed of.
/// Access is gated to users who've purchased a course; admin can block a
/// specific user's access outright. Embedded as a bottom-nav tab body
/// (`showAppBar: false` equivalent — no own AppBar), since [MainShellScreen]
/// already renders the shared [DynamicTopBar] above it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/community_chat_provider.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input_bar.dart';
import '../widgets/unlock_prompt.dart';

/// Displays the global chat feed, or a locked/blocked state, depending on
/// the current user's [ChatAccess].
class ChatFeedScreen extends ConsumerWidget {
  /// Constructs a [ChatFeedScreen].
  const ChatFeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(chatAccessProvider);

    return Column(
      children: [
        const _DemoAccessSelector(),
        Expanded(
          child: switch (access) {
            ChatAccess.locked => const UnlockPrompt(),
            ChatAccess.blocked => const _BlockedState(),
            ChatAccess.active => const _ActiveFeed(),
          },
        ),
      ],
    );
  }
}

/// Phase 1 placeholder only: real access comes from course-purchase status
/// (Phase 3) and admin block/unblock actions (backend-side, no ETA yet),
/// neither of which exists in the app yet. This selector lets all three UI
/// states be demoed until that real access check is wired in.
class _DemoAccessSelector extends ConsumerWidget {
  const _DemoAccessSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(chatAccessProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      child: Row(
        children: [
          Text('Demo access:', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: 8),
          Expanded(
            child: SegmentedButton<ChatAccess>(
              segments: const [
                ButtonSegment(value: ChatAccess.locked, label: Text('Locked')),
                ButtonSegment(
                    value: ChatAccess.blocked, label: Text('Blocked')),
                ButtonSegment(value: ChatAccess.active, label: Text('Active')),
              ],
              selected: {access},
              onSelectionChanged: (selection) =>
                  ref.read(chatAccessProvider.notifier).state = selection.first,
            ),
          ),
        ],
      ),
    );
  }
}

/// Scrollable message feed + composer for users with active chat access.
class _ActiveFeed extends ConsumerWidget {
  const _ActiveFeed();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = ref.watch(chatMessagesProvider);

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding:
                const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            itemCount: messages.length,
            itemBuilder: (context, index) =>
                MessageBubble(message: messages[index]),
          ),
        ),
        MessageInputBar(
          onSend: (text) =>
              ref.read(chatMessagesProvider.notifier).postMessage(text),
        ),
      ],
    );
  }
}

/// Shown to users the admin has blocked from Community Chat.
class _BlockedState extends StatelessWidget {
  const _BlockedState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.block_rounded,
                  size: 64, color: theme.colorScheme.error),
            ),
            const SizedBox(height: 24),
            Text(
              "You've been blocked",
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'An admin has restricted your access to Community Chat.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
