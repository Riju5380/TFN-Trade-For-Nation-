import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../models/paper_position_model.dart';
import '../providers/positions_provider.dart';
import '../providers/segments_provider.dart';
import '../utils/money_format.dart';
import '../utils/trade_format.dart';
import '../providers/chart_provider.dart';
import 'position_tile.dart';

/// The Positions tab of the Portfolio (docs/paper-trading/PHASE_2 §6.6):
/// segment chips, the server's totals, one row per open position with an Exit
/// button, and "Square off all" for one segment.
///
/// Positions of a segment the admin has since switched off stay visible and
/// closable — closing is always allowed.
class PositionsTab extends ConsumerStatefulWidget {
  /// Constructs a [PositionsTab].
  const PositionsTab({super.key});

  @override
  ConsumerState<PositionsTab> createState() => _PositionsTabState();
}

class _PositionsTabState extends ConsumerState<PositionsTab> {
  /// The chosen segment chip, or `null` for "All".
  String? _segment;

  /// Segments to offer as chips: every enabled segment plus any segment the
  /// user still holds a position in.
  List<String> _chips(PositionsState state) {
    final keys = <String>{
      for (final s in ref.watch(segmentsProvider).info?.segments ?? const [])
        if (s.enabled && s.key != 'ipo') s.key,
      for (final p in state.positions) p.segment,
    };
    return keys.toList();
  }

  /// Confirms, then closes one position at market.
  Future<void> _exit(PaperPosition position) async {
    final confirmed = await _confirm(
      title: 'Exit ${position.symbol}?',
      message: position.segment == 'futures'
          ? 'This closes your whole ${position.symbol} position at the market '
              'price. The margin held for it is released.'
          : position.quantity == 1
              ? 'This closes your 1 ${position.isShort ? 'shorted ' : ''}share at '
                  'the market price.'
              : 'This closes all ${position.quantity} '
                  '${position.isShort ? 'shorted ' : ''}shares at the market '
                  'price.',
      action: 'Exit position',
    );
    if (!confirmed || !mounted) return;

    final result =
        await ref.read(positionsProvider.notifier).squareOff(position);
    if (!mounted) return;
    final pnl = result.value?.trade?.realizedPnl;
    final text = result.error ??
        (pnl == null
            ? '${position.symbol} closed.'
            : '${position.symbol} closed. P&L ${formatMoney(pnl, signed: true)}');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Confirms, then closes every open position of [segment].
  Future<void> _exitAll(String segment, List<PaperPosition> positions) async {
    final confirmed = await _confirm(
      title: 'Square off all?',
      message: 'This closes all ${positions.length} open $segment position'
          '${positions.length == 1 ? '' : 's'} at the market price.',
      action: 'Square off all',
    );
    if (!confirmed || !mounted) return;

    // Remember each position's name now: after the call the list changes.
    final names = {for (final p in positions) p.id: p.symbol};
    final result =
        await ref.read(positionsProvider.notifier).squareOffAll(segment);
    if (!mounted) return;

    final all = result.value;
    if (all == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.error ?? 'Failed.')));
      return;
    }
    if (all.failedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Closed ${all.results.length} positions.')),
      );
      return;
    }
    // Some failed: list each failure with the server's message.
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Closed ${all.results.length - all.failedCount} of '
          '${all.results.length}',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in all.results.where((r) => !r.ok))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${names[item.positionId] ?? 'Position'}: '
                  '${item.message ?? 'Could not be closed.'}',
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// A yes/no dialog; returns true only when the user confirms.
  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(positionsProvider);
    final notifier = ref.read(positionsProvider.notifier);

    if (!state.hasLoaded || (state.isLoading && state.positions.isEmpty)) {
      if (state.error != null) {
        return AppInlineMessage(
          message: state.error!,
          icon: Icons.cloud_off_rounded,
          onRetry: notifier.load,
        );
      }
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && state.positions.isEmpty) {
      return AppInlineMessage(
        message: state.error!,
        icon: Icons.cloud_off_rounded,
        onRetry: notifier.load,
      );
    }

    final chips = _chips(state);
    // If the chosen segment has no chip any more, fall back to All.
    final selected = chips.contains(_segment) ? _segment : null;
    final shown = [
      for (final p in state.positions)
        if (selected == null || p.segment == selected) p,
    ];

    return RefreshIndicator(
      onRefresh: notifier.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (chips.isNotEmpty) _segmentChips(chips, selected),
          if (selected == null && state.positions.isNotEmpty)
            _TotalsCard(totals: state.totals),
          if (selected != null && shown.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _exitAll(selected, shown),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Square off all'),
              ),
            ),
          if (shown.isEmpty)
            const SizedBox(
              height: 360,
              child: TfnEmptyState(
                icon: Icons.pie_chart_outline_rounded,
                title: 'No open positions',
                message: 'Positions you open will appear here with live '
                    'profit and loss.',
              ),
            )
          else
            for (final position in shown)
              _PositionRow(position: position, onExit: () => _exit(position)),
        ],
      ),
    );
  }

  /// The "All · Equity · …" chip row.
  Widget _segmentChips(List<String> chips, String? selected) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: selected == null,
            onSelected: (_) => setState(() => _segment = null),
          ),
          for (final key in chips)
            ChoiceChip(
              label: Text(key[0].toUpperCase() + key.substring(1)),
              selected: selected == key,
              onSelected: (_) => setState(() => _segment = key),
            ),
        ],
      ),
    );
  }
}

/// The server's totals across all open positions.
class _TotalsCard extends StatelessWidget {
  final PositionTotals totals;

  const _TotalsCard({required this.totals});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget figure(String label, double value, {bool pnl = false}) {
      return Expanded(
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
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          figure('Unrealised P&L', totals.unrealizedPnl, pnl: true),
          figure('Realised (open)', totals.realizedPnl, pnl: true),
          figure('Margin blocked', totals.marginBlocked),
        ],
      ),
    );
  }
}

/// One position row. For a futures row it first learns the contract's lot size
/// (a position carries contracts only), so the quantity can read "2 lots
/// (150)"; until that is known, or if it fails, the plain contract count shows.
class _PositionRow extends ConsumerWidget {
  final PaperPosition position;
  final VoidCallback onExit;

  const _PositionRow({required this.position, required this.onExit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lotSize = position.segment == 'futures'
        ? ref
            .watch(instrumentLotSizeProvider(position.instrumentId))
            .valueOrNull
        : null;
    return PositionTile(
      position: position,
      onExit: onExit,
      lotSize: lotSize ?? 1,
    );
  }
}
