import 'package:flutter/material.dart';
import '../../../core/theme/trading_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../models/paper_trade_model.dart';
import '../providers/trades_provider.dart';
import '../utils/money_format.dart';
import '../utils/trade_format.dart';
import '../widgets/paged_list_view.dart';

/// The trade history: every fill, newest first, optionally limited to a date
/// range (docs/paper-trading/PHASE_2 §6.8).
///
/// Reached from the Portfolio's history button. The date picker only lets the
/// user choose an end date on or after the start date, which is the server's
/// rule (`to` ≥ `from`).
class TradesScreen extends ConsumerStatefulWidget {
  /// Constructs a [TradesScreen].
  const TradesScreen({super.key});

  @override
  ConsumerState<TradesScreen> createState() => _TradesScreenState();
}

class _TradesScreenState extends ConsumerState<TradesScreen> {
  /// The chosen range, or `null` for all time.
  DateTimeRange? _range;

  /// Opens the date-range picker and applies the choice.
  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: _range,
    );
    if (picked != null) setState(() => _range = picked);
  }

  @override
  Widget build(BuildContext context) {
    final TradesFilter filter = (from: _range?.start, to: _range?.end);
    final state = ref.watch(tradesProvider(filter));
    final notifier = ref.read(tradesProvider(filter).notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: TfnAppBar(
        pageTitle: 'Trades',
        pageActions: [
          IconButton(
            icon: const Icon(Icons.date_range_rounded),
            tooltip: 'Filter by date',
            onPressed: _pickRange,
          ),
        ],
      ),
      body: PagedListView<PaperTrade>(
        state: state,
        onRefresh: notifier.refresh,
        onLoadMore: notifier.loadMore,
        header: _range == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    label: Text(
                      '${formatDate(_range!.start)} – ${formatDate(_range!.end)}',
                      style: theme.textTheme.labelMedium,
                    ),
                    onDeleted: () => setState(() => _range = null),
                  ),
                ),
              ),
        empty: const TfnEmptyState(
          icon: Icons.swap_horiz_rounded,
          title: 'No trades',
          message: 'Executed trades will be listed here.',
        ),
        itemBuilder: (context, trade) => _TradeTile(trade: trade),
      ),
    );
  }
}

/// One executed trade row.
class _TradeTile extends StatelessWidget {
  final PaperTrade trade;

  const _TradeTile({required this.trade});

  /// "open" → "Opened", and so on, for the position-effect tag.
  static String _effect(String effect) {
    switch (effect) {
      case 'open':
        return 'Opened';
      case 'add':
        return 'Added';
      case 'reduce':
        return 'Reduced';
      case 'close':
        return 'Closed';
      case 'flip':
        return 'Flipped';
      default:
        return effect;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isBuy = trade.side != 'sell';
    final trading = TradingColors.of(context);
    final badge = systemSourceLabel(trade.source);
    const figures = [FontFeature.tabularFigures()];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${isBuy ? 'BUY' : 'SELL'} ${trade.symbol ?? ''}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isBuy ? trading.buy : trading.sell,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                _effect(trade.positionEffect),
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _line(
            '${trade.quantity} @ ${formatMoney(trade.price)}',
            formatMoney(trade.contractValue),
            theme,
          ),
          _line(
            'Cash',
            formatMoney(trade.cashEffect, signed: true),
            theme,
          ),
          if (trade.charges > 0)
            _line('Charges', formatMoney(trade.charges), theme),
          if (trade.realizedPnl != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Profit / loss', style: theme.textTheme.bodyMedium),
                  Text(
                    formatMoney(trade.realizedPnl, signed: true),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: pnlColor(trade.realizedPnl, scheme),
                      fontFeatures: figures,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  formatDateTime(trade.executedAt),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              if (badge != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: scheme.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// A label on the left and a figure on the right.
  Widget _line(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
