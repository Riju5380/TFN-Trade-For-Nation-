/// List tile widget for the Support feature.
///
/// Shows one [SupportTicket]'s subject, channel, status, and last-updated
/// date — no unread/preview text, since a ticket is a lead-capture record,
/// not a message (REQUIREMENTS.md §10).
library;

import 'package:flutter/material.dart';
import '../models/support_ticket_model.dart';

/// Displays a single [SupportTicket] as a tappable list tile.
class SupportTicketTile extends StatelessWidget {
  /// The ticket this tile represents.
  final SupportTicket ticket;

  /// Called when the tile is tapped.
  final VoidCallback onTap;

  /// Constructs a [SupportTicketTile].
  const SupportTicketTile({
    super.key,
    required this.ticket,
    required this.onTap,
  });

  /// Month abbreviations — no `intl` dependency exists in this project, so
  /// this stays a small manual lookup (same convention `LiveCallCard` uses).
  static const _monthAbbreviations = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Formats [updatedAt] as e.g. "Aug 21".
  String _formatUpdatedAt(DateTime updatedAt) {
    return '${_monthAbbreviations[updatedAt.month - 1]} ${updatedAt.day}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          ticket.channel == SupportTicketChannel.call
              ? Icons.call_outlined
              : Icons.chat_outlined,
        ),
        title:
            Text(ticket.subject, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('Updated ${_formatUpdatedAt(ticket.updatedAt)}'),
        trailing: _StatusPill(status: ticket.status),
      ),
    );
  }
}

/// Small pill showing [SupportTicket.status].
class _StatusPill extends StatelessWidget {
  final SupportTicketStatus status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = status == SupportTicketStatus.open ||
        status == SupportTicketStatus.inProgress;
    final color =
        isActive ? theme.colorScheme.primary : theme.colorScheme.outline;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.label,
        style: theme.textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
