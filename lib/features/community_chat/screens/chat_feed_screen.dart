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
class ChatFeedScreen extends StatelessWidget {
  /// Constructs a [ChatFeedScreen].
  const ChatFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Locked until Phase 3 wires real course-purchase-based access — no
    // more demo toggle to preview Blocked/Active from the UI.
    const access = ChatAccess.locked;

    return switch (access) {
      ChatAccess.locked => const UnlockPrompt(),
      ChatAccess.blocked => const _BlockedState(),
      ChatAccess.active => const _ActiveFeed(),
    };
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
