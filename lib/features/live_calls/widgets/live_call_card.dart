/// Card widget for the Live Calls feature.
///
/// Shows one [LiveCall]'s full structured detail — symbol/action, segment
/// and time frame, entry/target/stop-loss, risk level, an optional chart
/// image, and its current status.
library;

import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../models/live_call_model.dart';

/// Displays a single [LiveCall] as a card.
class LiveCallCard extends StatelessWidget {
  /// The call this card represents.
  final LiveCall call;

  /// Constructs a [LiveCallCard] for the given [call].
  const LiveCallCard({super.key, required this.call});

  /// Month abbreviations for [_formatPublishedAt] — no `intl` dependency
  /// exists in this project, so this stays a small manual lookup.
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
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeaderRow(call: call),
          const SizedBox(height: 8),
          _TagsRow(call: call),
          const SizedBox(height: 18),
          _PricesRow(call: call),
          if (call.riskLevel != null) ...[
            const SizedBox(height: 16),
            _RiskLevelChip(riskLevel: call.riskLevel!),
          ],
          if (call.description != null) ...[
            const SizedBox(height: 14),
            Text(call.description!, style: theme.textTheme.bodyLarge),
          ],
          if (call.chartImageUrl != null) ...[
            const SizedBox(height: 14),
            _ChartImage(url: call.chartImageUrl!),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StatusChip(status: call.status),
              Text(
                _formatPublishedAt(call.publishedAt),
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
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
    final scheme = theme.colorScheme;
    final isBuy = call.action == LiveCallAction.buy;
    final background = isBuy ? scheme.primaryContainer : scheme.errorContainer;
    final foreground =
        isBuy ? scheme.onPrimaryContainer : scheme.onErrorContainer;

    return Row(
      children: [
        Expanded(
          child: Text(
            call.exchange == null
                ? call.symbol
                : '${call.symbol} · ${call.exchange}',
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          child: Text(
            isBuy ? 'BUY' : 'SELL',
            style: theme.textTheme.labelMedium?.copyWith(
              color: foreground,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }
}

/// Segment · Time Frame · (Options-only) Strike/Type/Expiry, shown as small
/// muted mono text.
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
      style: theme.textTheme.labelMedium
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
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(child: _PriceTile(label: 'Entry', value: call.entryPrice)),
        if (call.targetPrice != null)
          Expanded(
            child: _PriceTile(
              label: 'Target',
              value: call.targetPrice,
              color: scheme.primary,
            ),
          ),
        if (call.stopLoss != null)
          Expanded(
            child: _PriceTile(
              label: 'Stop Loss',
              value: call.stopLoss,
              color: scheme.error,
            ),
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
        Text(
          label,
          style: theme.textTheme.labelMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          value == null ? '—' : value!.toStringAsFixed(2),
          style: theme.textTheme.titleLarge?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Small outlined pill showing the admin-defined risk level string verbatim —
/// never a hardcoded 3-way switch, since this list is admin-managed (§3).
class _RiskLevelChip extends StatelessWidget {
  final String riskLevel;

  const _RiskLevelChip({required this.riskLevel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Text('Risk: $riskLevel', style: theme.textTheme.labelMedium),
    );
  }
}

/// Small pill showing [LiveCall.status]: green while open, grey once it has
/// expired or closed.
class _StatusChip extends StatelessWidget {
  final LiveCallStatus status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isOpen = status == LiveCallStatus.active;
    final foreground = isOpen ? scheme.onPrimaryContainer : scheme.outline;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isOpen ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Text(
        status.label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: foreground,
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
      borderRadius: BorderRadius.circular(16),
      child: Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      ),
    );
  }
}
