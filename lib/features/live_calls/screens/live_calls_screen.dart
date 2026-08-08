/// Live Calls screen — reachable from Home's "Live Calls" quick action.
///
/// Per REQUIREMENTS.md §5a: admin posts messages (a header + short
/// description) to the Live Calls feed. Only users who have an active
/// course purchase or a wallet top-up can access this screen — other
/// users see a locked/upsell state instead.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/admin_message_model.dart';
import '../providers/live_calls_provider.dart';
import '../widgets/admin_message_card.dart';

/// Displays admin-posted Live Calls messages, gated behind course
/// purchase / wallet top-up access.
class LiveCallsScreen extends ConsumerWidget {
  /// Constructs a [LiveCallsScreen].
  const LiveCallsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasAccess = ref.watch(liveCallsAccessProvider);
    final messages = ref.watch(liveCallMessagesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Calls'),
        actions: [
          // Phase 1 placeholder only: real access comes from auth (course
          // purchase, Phase 2) and wallet (top-up, Phase 5) state, neither of
          // which exists yet. This toggle lets both UI states be demoed
          // until that real eligibility check is wired in.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              children: [
                const Text('Demo access', style: TextStyle(fontSize: 12)),
                Switch(
                  value: hasAccess,
                  onChanged: (value) =>
                      ref.read(liveCallsAccessProvider.notifier).state = value,
                ),
              ],
            ),
          ),
        ],
      ),
      body: hasAccess ? _MessageList(messages: messages) : const _LockedState(),
    );
  }
}

/// Scrollable list of [AdminMessageCard]s for eligible users.
class _MessageList extends StatelessWidget {
  final List<AdminMessage> messages;

  const _MessageList({required this.messages});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16.0),
      itemCount: messages.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) =>
          AdminMessageCard(message: messages[index]),
    );
  }
}

/// Upsell state shown to users without course-purchase or wallet-top-up access.
class _LockedState extends StatelessWidget {
  const _LockedState();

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
                color:
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.lock_rounded,
                  size: 64, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 24),
            Text(
              'Live Calls Locked',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Purchase any active course or top up your virtual wallet balance '
              'to unlock Live Calls updates.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
