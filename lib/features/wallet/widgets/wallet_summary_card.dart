import 'package:flutter/material.dart';
import '../../courses/course_format.dart';
import '../models/paper_wallet_model.dart';

/// Slim card shown above the Market tabs: the virtual balance and how long the
/// paid quarter lasts (docs/paper-trading/PHASE_1_Foundation.md §6.3).
///
/// Display only — it formats what the server sent and never computes money.
/// Shows `available_balance` (the spendable figure, after money held for
/// pending orders and margin), not the raw `balance` (PHASE_2 §6.9).
class WalletSummaryCard extends StatelessWidget {
  /// The active wallet to summarise.
  final PaperWallet wallet;

  /// Called when the card is tapped (opens the wallet and cash ledger).
  /// `null` makes the card plain, non-tappable text.
  final VoidCallback? onTap;

  /// Constructs a [WalletSummaryCard].
  const WalletSummaryCard({super.key, required this.wallet, this.onTap});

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

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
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
                  Text('Available balance', style: theme.textTheme.labelSmall),
                  Text(
                    formatRupees(wallet.availableBalance),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  // Money held as margin for futures and shorts (PHASE_3 §6.4).
                  if (wallet.marginUsed > 0)
                    Text(
                      'Margin used ${formatRupees(wallet.marginUsed)}',
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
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
            if (onTap != null)
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
