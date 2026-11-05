/// Card widget for the Live Calls feature.
///
/// Shows one [LiveCall]'s full structured detail — symbol/action, segment
/// and time frame, entry/target/stop-loss, risk level, an optional chart
/// image, and its current status. Replaces the old, much simpler
/// `AdminMessageCard` (header + description only).
library;

import 'package:flutter/material.dart';
import '../models/live_call_model.dart';

/// Displays a single [LiveCall] as a card.
class LiveCallCard extends StatelessWidget {
  /// The call this card represents.
  final LiveCall call;

  /// Constructs a [LiveCallCard] for the given [call].
  const LiveCallCard({super.key, required this.call});

  /// Month abbreviations for [_formatPublishedAt] — no `intl` dependency
  /// exists in this project, so this stays a small manual lookup (same
  /// convention as the card this replaces used).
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

  /// Formats [publishedAt] as e.g. "Aug 14, 09:15".
  String _formatPublishedAt(DateTime publishedAt) {
    final month = _monthAbbreviations[publishedAt.month - 1];
    final hour = publishedAt.hour.toString().padLeft(2, '0');
    final minute = publishedAt.minute.toString().padLeft(2, '0');
    return '$month ${publishedAt.day}, $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HeaderRow(call: call),
            const SizedBox(height: 6),
            _TagsRow(call: call),
            const SizedBox(height: 12),
            _PricesRow(call: call),
            if (call.riskLevel != null) ...[
              const SizedBox(height: 10),
              _RiskLevelChip(riskLevel: call.riskLevel!),
            ],
            if (call.description != null) ...[
              const SizedBox(height: 10),
              Text(call.description!, style: theme.textTheme.bodyMedium),
            ],
            if (call.chartImageUrl != null) ...[
              const SizedBox(height: 12),
              _ChartImage(url: call.chartImageUrl!),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StatusChip(status: call.status),
                Text(
                  _formatPublishedAt(call.publishedAt),
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Symbol + Buy/Sell badge, e.g. "ADANIPOWER" next to a green "BUY" pill.
class _HeaderRow extends StatelessWidget {
  final LiveCall call;

  const _HeaderRow({required this.call});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBuy = call.action == LiveCallAction.buy;
    final actionColor = isBuy ? Colors.green : Colors.red;

    return Row(
      children: [
        Expanded(
          child: Text(
            call.exchange == null
                ? call.symbol
                : '${call.symbol} · ${call.exchange}',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: actionColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            isBuy ? 'BUY' : 'SELL',
            style: theme.textTheme.labelMedium
                ?.copyWith(color: actionColor, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

/// Segment · Time Frame · (Options-only) Strike/Type/Expiry, shown as small
/// muted text.
class _TagsRow extends StatelessWidget {
  final LiveCall call;

  const _TagsRow({required this.call});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parts = [call.segment.label, call.timeFrame.label];

    if (call.segment == LiveCallSegment.options) {
      if (call.strikePrice != null) parts.add('Strike ${call.strikePrice}');
      if (call.optionType != null) parts.add(call.optionType!.label);
    }
    if (call.expiryDate != null) {
      parts.add('Exp ${call.expiryDate!.day}/${call.expiryDate!.month}');
    }

    return Text(
      parts.join('  ·  '),
      style: theme.textTheme.labelSmall
          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
  }
}

/// Entry / Target / Stop Loss, side by side — only the non-null ones show.
class _PricesRow extends StatelessWidget {
  final LiveCall call;

  const _PricesRow({required this.call});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _PriceTile(label: 'Entry', value: call.entryPrice)),
        if (call.targetPrice != null)
          Expanded(
            child: _PriceTile(
                label: 'Target', value: call.targetPrice, color: Colors.green),
          ),
        if (call.stopLoss != null)
          Expanded(
            child: _PriceTile(
                label: 'Stop Loss', value: call.stopLoss, color: Colors.red),
          ),
      ],
    );
  }
}

/// One label + price value in [_PricesRow].
class _PriceTile extends StatelessWidget {
  final String label;
  final double? value;
  final Color? color;

  const _PriceTile({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: theme.textTheme.labelSmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        Text(
          value == null ? '—' : value!.toStringAsFixed(2),
          style: theme.textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }
}

/// Small pill showing the admin-defined risk level string verbatim — never
/// a hardcoded 3-way switch, since this list is admin-managed (§3).
class _RiskLevelChip extends StatelessWidget {
  final String riskLevel;

  const _RiskLevelChip({required this.riskLevel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text('Risk: $riskLevel', style: theme.textTheme.labelSmall),
    );
  }
}

/// Small pill showing [LiveCall.status].
class _StatusChip extends StatelessWidget {
  final LiveCallStatus status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOpen = status == LiveCallStatus.active;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: (isOpen ? theme.colorScheme.primary : theme.colorScheme.outline)
            .withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status.label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: isOpen ? theme.colorScheme.primary : theme.colorScheme.outline,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Loads and shows a call's optional chart image, failing gracefully if the
/// URL can't be reached.
class _ChartImage extends StatelessWidget {
  final String url;

  const _ChartImage({required this.url});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      ),
    );
  }
}
