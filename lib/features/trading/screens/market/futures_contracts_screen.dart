import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/app_inline_message.dart';
import '../../../../core/widgets/tfn_app_bar.dart';
import '../../providers/futures_provider.dart';
import '../../providers/segments_provider.dart';
import '../../utils/futures_expiry.dart';
import '../../widgets/instrument_list_item.dart';

/// The second level of browsing futures (docs/paper-trading PHASE_3 §6.1): one
/// underlying's expiry dates as chips, and the contract for the chosen expiry.
/// Tapping a contract opens the normal instrument detail (chart, bid/ask,
/// Buy/Sell with lots).
///
/// Route: `/market/futures/:id?expiry=YYYY-MM-DD`. The id picks the underlying
/// from the cached list; `expiry` (optional) picks the first chip, otherwise
/// the nearest expiry is chosen.
class FuturesContractsScreen extends ConsumerStatefulWidget {
  /// The underlying's server id.
  final int underlyingId;

  /// Expiry to start on (`YYYY-MM-DD`), or `null` for the nearest.
  final String? initialExpiry;

  /// Constructs a [FuturesContractsScreen].
  const FuturesContractsScreen({
    super.key,
    required this.underlyingId,
    this.initialExpiry,
  });

  @override
  ConsumerState<FuturesContractsScreen> createState() =>
      _FuturesContractsScreenState();
}

class _FuturesContractsScreenState
    extends ConsumerState<FuturesContractsScreen> {
  /// The expiry chosen by the user; `null` until they tap a chip.
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final underlyings = ref.watch(underlyingsProvider('futures'));
    return underlyings.when(
      loading: () =>
          _frame('Futures', const Center(child: CircularProgressIndicator())),
      error: (error, _) => _frame(
        'Futures',
        AppInlineMessage(
          message: error is ApiException
              ? error.message
              : 'Could not reach the server. Check your connection.',
          icon: Icons.cloud_off_rounded,
          onRetry: () => ref.invalidate(underlyingsProvider('futures')),
        ),
      ),
      data: (all) {
        final matches = all.where((u) => u.id == widget.underlyingId);
        if (matches.isEmpty) {
          return _frame(
              'Futures', const Center(child: Text('Underlying not found.')));
        }
        final underlying = matches.first;
        final expiries = underlying.futuresExpiries;
        final expiry = _picked ??
            (expiries.contains(widget.initialExpiry)
                ? widget.initialExpiry
                : (expiries.isEmpty ? null : expiries.first));
        return _frame(
          underlying.name,
          expiry == null
              ? const Center(child: Text('No contracts available.'))
              : Column(
                  children: [
                    _ExpiryChips(
                      expiries: expiries,
                      selected: expiry,
                      onPick: (value) => setState(() => _picked = value),
                    ),
                    Expanded(
                      child: _Contracts(
                        underlying: underlying.name,
                        expiry: expiry,
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  /// The page chrome shared by every state.
  Widget _frame(String title, Widget body) {
    return Scaffold(
      appBar: TfnAppBar(pageTitle: title),
      body: SafeArea(child: body),
    );
  }
}

/// A horizontally scrolling row of expiry-date chips.
class _ExpiryChips extends StatelessWidget {
  final List<String> expiries;
  final String selected;
  final ValueChanged<String> onPick;

  const _ExpiryChips({
    required this.expiries,
    required this.selected,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        itemCount: expiries.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) => ChoiceChip(
          label: Text(expiryLabel(expiries[index])),
          selected: expiries[index] == selected,
          onSelected: (_) => onPick(expiries[index]),
        ),
      ),
    );
  }
}

/// The contract(s) for one underlying and expiry, with the expiry-day note.
class _Contracts extends ConsumerWidget {
  final String underlying;
  final String expiry;

  const _Contracts({required this.underlying, required this.expiry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contracts = ref.watch(
      futuresContractsProvider((underlying: underlying, expiry: expiry)),
    );
    final status = ref.watch(segmentsProvider).info?.byKey('futures');
    final theme = Theme.of(context);

    // The server's market-closed state, shown once above the contracts.
    final opens =
        status?.openTime == null ? '' : ' — opens ${status!.openTime}';
    final closed =
        status != null && !status.isOpen ? 'Market closed$opens' : null;
    final expiryNote = expiryDayNote(
      expiry: expiry,
      now: DateTime.now(),
      closeTime: status?.closeTime,
    );

    return contracts.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => AppInlineMessage(
        message: error is ApiException
            ? error.message
            : 'Could not reach the server. Check your connection.',
        icon: Icons.cloud_off_rounded,
        onRetry: () => ref.invalidate(futuresContractsProvider),
      ),
      data: (items) => ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        children: [
          for (final note in [closed, expiryNote])
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  note,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No contract for this expiry.')),
            ),
          for (final contract in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InstrumentListItem(
                instrument: contract,
                onTap: () => context.push('/market/detail', extra: contract),
              ),
            ),
        ],
      ),
    );
  }
}
