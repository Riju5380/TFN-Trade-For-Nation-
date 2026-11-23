import 'package:flutter/material.dart';
import '../../../core/theme/trading_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../../trading/models/wallet_transaction_model.dart';
import '../../trading/providers/ledger_provider.dart';
import '../../trading/utils/money_format.dart';
import '../../trading/utils/trade_format.dart';
import '../../trading/widgets/paged_list_view.dart';
import '../models/paper_wallet_model.dart';
import '../providers/paper_wallet_provider.dart';
import '../widgets/account_status_banners.dart';

/// The Paper Trading wallet: the money breakdown on top and the cash ledger
/// below (docs/paper-trading/PHASE_2 §6.9).
///
/// Opened by tapping the balance card at the top of the Market tab. Every
/// figure is the server's. The ledger lists cash only — money held for pending
/// orders or margin never appears there.
class PaperWalletScreen extends ConsumerStatefulWidget {
  /// Constructs a [PaperWalletScreen].
  const PaperWalletScreen({super.key});

  @override
  ConsumerState<PaperWalletScreen> createState() => _PaperWalletScreenState();
}

class _PaperWalletScreenState extends ConsumerState<PaperWalletScreen> {
  @override
  void initState() {
    super.initState();
    // Trades only update the cash figures instantly; P&L and account value
    // come from the full wallet, so re-read it (quietly) whenever this screen
    // opens. Done after the first frame so it never rebuilds mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(paperWalletProvider.notifier).load(silent: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(paperWalletProvider).wallet;
    final state = ref.watch(ledgerProvider);
    final notifier = ref.read(ledgerProvider.notifier);

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Paper wallet'),
      body: PagedListView<WalletTransaction>(
        state: state,
        // Refreshing the ledger also refreshes the balances above it.
        onRefresh: () async {
          ref.read(paperWalletProvider.notifier).load(silent: true);
          await notifier.refresh();
        },
        onLoadMore: notifier.loadMore,
        header: wallet == null
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AccountStatusBanners(
                    wallet: wallet,
                    sideMargin: 0,
                    onOpenPositions: () => context.push('/portfolio'),
                  ),
                  const SizedBox(height: 10),
                  _Summary(wallet: wallet),
                ],
              ),
        empty: const TfnEmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: 'No transactions yet',
          message: 'Credits and trades will be listed here.',
        ),
        itemBuilder: (context, row) => _LedgerTile(row: row),
      ),
    );
  }
}

/// The balance breakdown card.
class _Summary extends StatelessWidget {
  final PaperWallet wallet;

  const _Summary({required this.wallet});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    Widget cell(String label, double value, {bool pnl = false}) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              Text(
                formatMoney(value, signed: pnl),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: pnl ? pnlColor(value, scheme) : null,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Available balance', style: theme.textTheme.labelMedium),
          Text(
            formatMoney(wallet.availableBalance),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [
            cell('Cash balance', wallet.balance.toDouble()),
            cell('Held for orders', wallet.blockedBalance),
          ]),
          Row(children: [
            cell('Unrealised P&L', wallet.unrealizedPnl, pnl: true),
            cell('Account value', wallet.accountValue),
          ]),
          Row(children: [
            cell('Margin used', wallet.marginUsed),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quarter ends',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    Text(
                      wallet.quarterEnd == null
                          ? '—'
                          : formatDate(wallet.quarterEnd!),
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text('Cash ledger', style: theme.textTheme.titleSmall),
        ],
      ),
    );
  }
}

/// One cash-ledger row: what happened, the signed amount and the balance after.
class _LedgerTile extends StatelessWidget {
  final WalletTransaction row;

  const _LedgerTile({required this.row});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // `amount` is always positive; `type` gives the sign and the colour.
    final color = row.isCredit
        ? TradingColors.forScheme(scheme).gain
        : TradingColors.forScheme(scheme).loss;
    final signed = '${row.isCredit ? '+' : '-'}${formatMoney(row.amount)}';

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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.label,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  formatDateTime(row.createdAt),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                signed,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                'Balance ${formatMoney(row.balanceAfter)}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
