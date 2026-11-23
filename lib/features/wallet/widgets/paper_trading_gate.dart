import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../../trading/providers/paper_trading_realtime_provider.dart';
import '../../trading/providers/price_feed_provider.dart';
import '../../trading/providers/segments_provider.dart';
import '../providers/paper_wallet_provider.dart';
import 'account_status_banners.dart';
import 'position_closed_banner.dart';
import 'wallet_summary_card.dart';

/// Guards the Market tab: shows [child] only when the user has an active Paper
/// Trading wallet (docs/paper-trading/PHASE_1_Foundation.md §6.1).
///
/// WHY a wrapper widget: the gate rule ("no active wallet → send them to
/// subscribe") applies to the whole tab, so one widget around
/// `MarketScreen` is simpler than checking inside every sub-tab.
///
/// States: loading → spinner; first load failed → message with Retry;
/// inactive → "Start paper trading"; expired → "Your quarter has ended";
/// active → the wallet balance card above [child].
class PaperTradingGate extends ConsumerWidget {
  /// The Market screen shown once the wallet is active.
  final Widget child;

  /// Constructs a [PaperTradingGate].
  const PaperTradingGate({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(paperWalletProvider);
    final wallet = state.wallet;

    if (wallet == null) {
      if (state.loadError != null) {
        return AppInlineMessage(
          message: state.loadError!,
          icon: Icons.cloud_off_rounded,
          onRetry: () => ref.read(paperWalletProvider.notifier).load(),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    if (wallet.isActive) {
      // Listen for the server's order updates (limit fills, expiries…) for as
      // long as the Market tab is up with an active wallet.
      ref.watch(paperTradingRealtimeProvider);
      // Stream live prices for every market the server has switched on, so the
      // prices on screen move as they change. (IPOs have no price channel.)
      for (final tab in ref.watch(enabledMarketTabsProvider)) {
        final segment = tab.segmentKey;
        if (segment != null && segment != 'ipo') {
          ref.watch(priceFeedProvider(segment));
        }
      }
      // The balance card sits above the Market screen; the screen keeps the
      // rest of the height.
      return Column(
        children: [
          WalletSummaryCard(
            wallet: wallet,
            onTap: () => context.push('/paper-trading/wallet'),
          ),
          // Risk warning / cash-locked notices from the server's wallet.
          AccountStatusBanners(
            wallet: wallet,
            onOpenPositions: () => context.push('/portfolio'),
          ),
          // A position the system closed (auto square-off or expiry).
          const PositionClosedBanner(),
          Expanded(child: child),
        ],
      );
    }

    final isExpired = wallet.isExpired;
    return TfnEmptyState(
      icon: Icons.candlestick_chart_rounded,
      title: isExpired ? 'Your quarter has ended' : 'Start paper trading',
      message: isExpired
          ? 'Renew to get a fresh virtual wallet and keep practising on real '
              'market prices.'
          : 'Subscribe to get virtual money and practise on real market '
              'prices — risk-free.',
      actionLabel: isExpired ? 'Renew' : 'Subscribe',
      onAction: () => context.push('/paper-trading/subscribe'),
    );
  }
}
