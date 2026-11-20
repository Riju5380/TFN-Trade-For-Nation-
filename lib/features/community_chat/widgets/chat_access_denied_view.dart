/// Widget for the Community Chat feature.
///
/// Shown when the Admin-configured access rule currently excludes the user
/// from the room — applies identically to viewing and sending, per
/// `COMMUNITY_CHAT_APP_DEV_GUIDE.md` §1. The `403`'s `required` field
/// (added 21 Aug 2026, §3.1's table) names exactly which rule is active, so
/// this shows a targeted message + only the relevant unlock button(s)
/// instead of always offering both — see [ChatAccessRequirement].
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../repository/community_chat_repository.dart';

/// Access-denied message with links to whichever of Courses/Paper Trading
/// currently unlocks the room, per [requirement].
class ChatAccessDeniedView extends StatelessWidget {
  /// Which specific rule is gating the room, or `null` if the backend
  /// didn't name one (an older backend, or an unrecognized value) — falls
  /// back to a generic message with both unlock buttons, the same
  /// behavior this screen always had before `required` existed.
  final ChatAccessRequirement? requirement;

  /// Constructs a [ChatAccessDeniedView].
  const ChatAccessDeniedView({super.key, this.requirement});

  /// The message shown above the unlock button(s), tailored to
  /// [requirement].
  String get _message {
    switch (requirement) {
      case ChatAccessRequirement.course:
        return 'You need an active course purchase to access Community '
            'Chat.';
      case ChatAccessRequirement.paperTrading:
        return 'You need an active Paper Trading subscription to access '
            'Community Chat.';
      case ChatAccessRequirement.paperTradingOrCourse:
        return 'You need either an active course purchase or a Paper '
            'Trading subscription to access Community Chat.';
      case ChatAccessRequirement.courseAndPaperTrading:
        return 'You need both an active course purchase AND an active '
            'Paper Trading subscription to access Community Chat.';
      case null:
        return "You don't currently have access to this chat. This can "
            'unlock via an active course purchase or a Paper Trading '
            'subscription.';
    }
  }

  /// Whether the "Explore Courses" button should show — every case except
  /// the one that's exclusively about Paper Trading.
  bool get _showCourses => requirement != ChatAccessRequirement.paperTrading;

  /// Whether the "Paper Trading" button should show — every case except
  /// the one that's exclusively about a course purchase.
  bool get _showPaperTrading => requirement != ChatAccessRequirement.course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        // Scrolls on short screens, and the large bottom padding lets the
        // buttons scroll clear of the floating bottom nav bar.
        padding: const EdgeInsets.fromLTRB(32, 32, 32, 130),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                color:
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.forum_rounded,
                  size: 64, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 32),
            Text(
              'Community Chat is locked',
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _message,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            if (_showCourses)
              FilledButton(
                onPressed: () => context.go('/courses'),
                child: const Text('Explore Courses'),
              ),
            if (_showCourses && _showPaperTrading) const SizedBox(height: 8),
            if (_showPaperTrading)
              OutlinedButton(
                // `push`, not `go` — Wallet is a top-level route outside
                // the shell, so `go` would replace the whole navigation
                // stack with it and leave no route underneath for the back
                // button to return to.
                onPressed: () => context.push('/wallet'),
                child: const Text('Paper Trading'),
              ),
          ],
        ),
      ),
    );
  }
}
