/// Support ticket list — reachable from the top bar's Support icon.
///
/// Shows the signed-in user's own tickets (`FLUTTER_APP_API_GUIDE.md`
/// §5.31), each just a lead-capture record — see REQUIREMENTS.md §10 for
/// why there's no message thread anywhere in this feature. Tapping a ticket
/// opens `TicketDetailScreen`; the floating action button opens
/// `ContactSupportFormScreen` to raise a new one.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../providers/support_tickets_provider.dart';
import '../widgets/support_ticket_tile.dart';

/// Displays the signed-in user's Support ticket history.
class TicketListScreen extends ConsumerWidget {
  /// Constructs a [TicketListScreen].
  const TicketListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(supportTicketsProvider);

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Support'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/support/new'),
        icon: const Icon(Icons.add),
        label: const Text('Contact Support'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(supportTicketsProvider.notifier).refresh(),
        child: _buildBody(context, ref, state),
      ),
    );
  }

  /// Picks the loading/error/empty/list state to show, per [state].
  Widget _buildBody(
      BuildContext context, WidgetRef ref, SupportTicketsState state) {
    if (state.isLoading && state.tickets.isEmpty) {
      return _scrollable(const Center(child: CircularProgressIndicator()));
    }

    if (state.error != null && state.tickets.isEmpty) {
      return _scrollable(
        AppInlineMessage(
          message: state.error!,
          icon: Icons.error_outline_rounded,
          onRetry: () => ref.read(supportTicketsProvider.notifier).refresh(),
        ),
      );
    }

    if (state.tickets.isEmpty) {
      return _scrollable(
        const SizedBox(
          height: 460,
          child: TfnEmptyState(
            icon: Icons.headset_mic_outlined,
            title: 'No tickets yet',
            message: 'You haven\'t contacted support yet. Tap "Contact '
                'Support" below to raise a ticket — our team will reach out '
                'over WhatsApp or by phone.',
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      itemCount: state.tickets.length,
      separatorBuilder: (context, index) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final ticket = state.tickets[index];
        return SupportTicketTile(
          ticket: ticket,
          onTap: () => context.push('/support/${ticket.id}'),
        );
      },
    );
  }

  /// Wraps a centered [child] in a scrollable so pull-to-refresh keeps
  /// working even on the loading/error/empty states, none of which are a
  /// scrollable list by themselves.
  Widget _scrollable(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }
}
