import 'package:flutter/material.dart';
import '../../../core/theme/trading_colors.dart';
import '../models/paper_position_model.dart';
import '../utils/money_format.dart';
import '../utils/trade_format.dart';
import 'risk_badge.dart';

/// One open position or holding (docs/paper-trading/PHASE_2 §6.6 and §6.7).
///
/// Shows symbol, a Long/Short tag, the absolute quantity, average price, last
/// price and profit/loss. Every figure is the server's; when the price feed is
/// stale the server sends `null` and the row shows "—" instead of a guess.
/// An Exit button appears when [onExit] is given (positions yes, holdings no).
class PositionTile extends StatelessWidget {
  /// The position to show.
  final PaperPosition position;

  /// Called when Exit is tapped. `null` hides the button.
  final VoidCallback? onExit;

  /// Units per lot, for a futures row (1 for a share). A position carries
  /// contracts only, so the lot size comes from the instrument; with more than
  /// 1 the quantity reads "2 lots (150)" instead of a bare "150".
  final int lotSize;

  /// Constructs a [PositionTile].
  const PositionTile({
    super.key,
    required this.position,
    this.onExit,
    this.lotSize = 1,
  });

  /// The quantity text: shares as they are, a future as lots plus contracts.
  String get _quantityText {
    if (lotSize <= 1 || position.quantity % lotSize != 0) {
      return position.segment == 'futures'
          ? '${position.quantity} contracts'
          : '${position.quantity}';
    }
    final lots = position.quantity ~/ lotSize;
    return '$lots ${lots == 1 ? 'lot' : 'lots'} (${position.quantity})';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pnl = position.unrealizedPnl;
    final change = position.dayChangePercent;
    final tag = position.isShort ? 'SHORT' : 'LONG';
    final trading = TradingColors.of(context);
    final tagColor = position.isShort ? trading.sell : trading.buy;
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
                  position.symbol,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tagColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tag,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: tagColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _figure('Qty', _quantityText, theme),
              _figure('Avg', formatMoney(position.averagePrice), theme),
              _figure(
                'LTP',
                position.isStale ? '—' : formatMoney(position.ltp),
                theme,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  pnl == null
                      ? 'P&L —'
                      : 'P&L ${formatMoney(pnl, signed: true)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: pnlColor(pnl, scheme),
                    fontWeight: FontWeight.w700,
                    fontFeatures: figures,
                  ),
                ),
              ),
              if (change != null)
                Text(
                  '${change >= 0 ? '+' : ''}${change.toStringAsFixed(2)}% today',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: pnlColor(change, scheme)),
                ),
            ],
          ),
          // Any margin row (a future, or a short share) shows what is blocked and
          // how close the ACCOUNT is to automatic square-off.
          if (position.isMargin)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Margin blocked ${formatMoney(position.marginBlocked)}',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  RiskBadge(risk: position.liquidationRisk),
                ],
              ),
            ),
          if (onExit != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: onExit,
                child: const Text('Exit'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// A small label above a value, sharing the row equally.
  Widget _figure(String label, String value, ThemeData theme) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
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
