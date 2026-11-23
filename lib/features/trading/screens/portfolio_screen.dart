import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../providers/positions_provider.dart';
import '../widgets/position_tile.dart';
import '../widgets/positions_tab.dart';

/// The portfolio: open Positions and equity Holdings, plus a shortcut to the
/// Trades history (docs/paper-trading/PHASE_2 §6.6–§6.8).
///
/// Reached from the Market header's "Portfolio" button. Profit/loss figures are
/// the server's; the screen only displays them.
class PortfolioScreen extends StatelessWidget {
  /// Which tab to open first: 0 = Positions, 1 = Holdings.
  final int initialTab;

  /// Constructs a [PortfolioScreen].
  const PortfolioScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab.clamp(0, 1),
      child: Scaffold(
        appBar: TfnAppBar(
          pageTitle: 'Portfolio',
          pageActions: [
            IconButton(
              icon: const Icon(Icons.history_rounded),
              tooltip: 'Trades',
              onPressed: () => context.push('/portfolio/trades'),
            ),
          ],
        ),
        body: const Column(
          children: [
            TabBar(tabs: [Tab(text: 'Positions'), Tab(text: 'Holdings')]),
            Expanded(
              child: TabBarView(children: [PositionsTab(), _HoldingsTab()]),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Holdings tab: shares the user owns outright (long equity only).
///
/// Same row as a position but with no Exit button (PHASE_2 §6.7). There are no
/// server totals for holdings, so none are shown.
class _HoldingsTab extends ConsumerWidget {
  const _HoldingsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holdings = ref.watch(holdingsProvider);
    return holdings.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppInlineMessage(
        message: error is ApiException
            ? error.message
            : 'Could not reach the server. Check your connection.',
        icon: Icons.cloud_off_rounded,
        onRetry: () => ref.invalidate(holdingsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const TfnEmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'No holdings yet',
            message: 'Shares you buy and keep will be listed here.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.refresh(holdingsProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [for (final p in items) PositionTile(position: p)],
          ),
        );
      },
    );
  }
}
