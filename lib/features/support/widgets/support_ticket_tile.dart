/// List tile widget for the Support feature.
///
/// Shows one [SupportTicket]'s subject, channel, status, and last-updated
/// date — no unread/preview text, since a ticket is a lead-capture record,
/// not a message (REQUIREMENTS.md §10).
library;

import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../models/support_ticket_model.dart';

/// Displays a single [SupportTicket] as a tappable card.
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
  /// this stays a small manual lookup.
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  ticket.channel == SupportTicketChannel.call
                      ? Icons.call_outlined
                      : Icons.chat_outlined,
                  size: 24,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket.subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Updated ${_formatUpdatedAt(ticket.updatedAt)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SupportStatusPill(status: ticket.status),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small pill showing a ticket's [SupportTicketStatus]: green while the
/// ticket is open or in progress, grey once it is resolved or rejected.
///
/// Shared by the ticket list and the ticket detail screen.
class SupportStatusPill extends StatelessWidget {
  /// The status to show.
  final SupportTicketStatus status;

  /// Constructs a [SupportStatusPill].
  const SupportStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isActive = status == SupportTicketStatus.open ||
        status == SupportTicketStatus.inProgress;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isActive ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Text(
        status.label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: isActive ? scheme.onPrimaryContainer : scheme.outline,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
