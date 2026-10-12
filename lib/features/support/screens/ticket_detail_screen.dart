/// Support ticket detail — shows one ticket's own fields only.
///
/// Per REQUIREMENTS.md §10 and `docs/FLUTTER_APP_API_GUIDE.md` §5.33's callout:
/// there is deliberately no reply/message endpoint, so this screen must
/// never grow a chat/reply UI — only subject/description/status/channel/
/// contact number, exactly what the backend returns.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/support_ticket_model.dart';
import '../repository/support_repository.dart';

/// Displays one Support ticket's fields, fetched by [ticketId].
class TicketDetailScreen extends ConsumerStatefulWidget {
  /// The ticket to display.
  final int ticketId;

  /// Constructs a [TicketDetailScreen] for [ticketId].
  const TicketDetailScreen({super.key, required this.ticketId});

  @override
  ConsumerState<TicketDetailScreen> createState() =>
      _TicketDetailScreenState();
}

class _TicketDetailScreenState extends ConsumerState<TicketDetailScreen> {
  SupportTicket? _ticket;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Fetches this ticket via `GET /support-tickets/{id}` (§5.33).
  Future<void> _load() async {
    final token = ref.read(authProvider).token;
    if (token == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final ticket = await ref
          .read(supportRepositoryProvider)
          .fetchTicket(widget.ticketId, token: token);
      if (!mounted) return;
      setState(() => _ticket = ticket);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.statusCode == 404
            ? "This ticket doesn't exist or isn't yours."
            : e.message;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Ticket Details'),
      body: _buildBody(),
    );
  }

  /// Picks the loading/error/detail state to show.
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return AppInlineMessage(
        message: _error!,
        icon: Icons.error_outline_rounded,
        onRetry: _load,
      );
    }

    final ticket = _ticket!;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ticket.subject,
            style:
                theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _StatusRow(status: ticket.status),
          const Divider(height: 32),
          _DetailRow(
            icon: ticket.channel == SupportTicketChannel.call
                ? Icons.call_outlined
                : Icons.chat_outlined,
            label: 'Channel',
            value: ticket.channel.label,
          ),
          _DetailRow(
            icon: Icons.phone_outlined,
            label: 'Contact Number',
            value: ticket.contactPhoneNumber,
          ),
          if (ticket.description != null && ticket.description!.isNotEmpty)
            _DetailRow(
              icon: Icons.notes_outlined,
              label: 'Description',
              value: ticket.description!,
            ),
          const SizedBox(height: 16),
          Text(
            'Our support team will reach out to you directly — over '
            'WhatsApp or by phone — there is no chat here to reply in.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Ticket status, shown as a labeled pill row.
class _StatusRow extends StatelessWidget {
  final SupportTicketStatus status;

  const _StatusRow({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text('Status: ', style: theme.textTheme.bodyMedium),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            status.label,
            style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

/// One icon + label + value row on the ticket detail screen.
class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
