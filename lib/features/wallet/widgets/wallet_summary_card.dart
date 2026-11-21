import 'package:flutter/material.dart';
import '../../courses/course_format.dart';
import '../models/paper_wallet_model.dart';

/// Slim card shown above the Market tabs: the virtual balance and how long the
/// paid quarter lasts (docs/paper-trading/PHASE_1_Foundation.md §6.3).
///
/// Display only — it formats what the server sent and never computes money.
/// From backend Phase 2 this card shows `available_balance` instead of
/// `balance`; that is a one-line change here once the model gains the field.
class WalletSummaryCard extends StatelessWidget {
  /// The active wallet to summarise.
  final PaperWallet wallet;

  /// Constructs a [WalletSummaryCard].
  const WalletSummaryCard({super.key, required this.wallet});

  /// "Expires in 12 days" / "Expires tomorrow" / "Expires today".
  /// Pure text logic split out so it is easy to test.
  static String expiryLabel(int daysLeft) {
    if (daysLeft <= 0) return 'Expires today';
    if (daysLeft == 1) return 'Expires tomorrow';
    return 'Expires in $daysLeft days';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.account_balance_wallet_outlined,
              size: 20, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Virtual balance', style: theme.textTheme.labelSmall),
                Text(
                  formatRupees(wallet.balance.toDouble()),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (wallet.quarterEnd != null)
            Text(
              expiryLabel(wallet.daysLeft),
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
