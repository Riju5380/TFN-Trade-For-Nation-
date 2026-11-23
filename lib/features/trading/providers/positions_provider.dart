import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../../wallet/providers/paper_wallet_provider.dart';
import '../models/order_rejection.dart';
import '../models/order_result_model.dart';
import '../models/paper_position_model.dart';
import '../models/wallet_balances_model.dart';
import '../repository/paper_trading_repository.dart';
import '../utils/client_order_id.dart';
import 'paper_trading_refresh_provider.dart';
import 'trade_action_result.dart';

/// What the Positions tab draws.
class PositionsState {
  /// Open positions across all segments (the screen filters by segment chip).
  final List<PaperPosition> positions;

  /// Totals the server computed for those positions.
  final PositionTotals totals;

  /// True while a (re)load is in flight.
  final bool isLoading;

  /// True once the first load has finished, successfully or not.
  final bool hasLoaded;

  /// Readable message from the last failed load, or `null`.
  final String? error;

  /// Constructs a [PositionsState].
  const PositionsState({
    this.positions = const [],
    this.totals = const PositionTotals(),
    this.isLoading = false,
    this.hasLoaded = false,
    this.error,
  });
}

/// Loads the open positions and closes them (one, or a whole segment).
///
/// Rules from docs/paper-trading/PHASE_2 §6.6 and §7:
///  - the P&L figures come from the server; refresh after every trade;
///  - closing is always a market order for the full quantity;
///  - one `client_order_id` per user action — a timeout is retried with the
///    SAME id, so a retry can never close twice.
class PositionsNotifier extends StateNotifier<PositionsState> {
  final Ref _ref;

  /// The idempotency keys of square-offs that have been sent but not yet
  /// answered definitively, keyed by position id. Kept after a network failure
  /// so the retry reuses the same id; removed once the server answers.
  final Map<int, String> _squareOffIds = {};

  /// Same idea for "square off all", keyed by segment.
  final Map<String, String> _squareOffAllIds = {};

  /// Counts loads so a slow, old answer cannot overwrite a newer one.
  int _requestId = 0;

  /// Constructs the notifier and loads straight away.
  PositionsNotifier(this._ref) : super(const PositionsState()) {
    load();
    // Reload quietly after a trade or a realtime order update.
    _ref.listen<int>(paperTradingRefreshProvider, (_, __) {
      if (mounted) load(silent: true);
    });
  }

  /// Fetches `GET /positions`.
  ///
  /// With [silent] true an already-loaded list stays on screen (no spinner,
  /// failures ignored) — used after a trade or on resume.
  Future<void> load({bool silent = false}) async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;
    final id = ++_requestId;
    if (!(silent && state.hasLoaded)) {
      state = PositionsState(
        positions: state.positions,
        totals: state.totals,
        isLoading: true,
        hasLoaded: state.hasLoaded,
      );
    }
    try {
      final result = await _ref
          .read(paperTradingRepositoryProvider)
          .fetchPositions(token: token);
      if (!mounted || id != _requestId) return;
      state = PositionsState(
        positions: result.positions,
        totals: result.totals,
        hasLoaded: true,
      );
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      if (e.body['required'] == 'paper_trading_subscription') {
        _ref.read(paperWalletProvider.notifier).load();
      }
      _loadFailed(e.message, silent);
    } catch (_) {
      if (!mounted || id != _requestId) return;
      _loadFailed('Could not reach the server. Check your connection.', silent);
    }
  }

  /// Records a load failure, unless it was a silent refresh of a working list.
  void _loadFailed(String message, bool silent) {
    if (silent && state.hasLoaded) {
      state = PositionsState(
        positions: state.positions,
        totals: state.totals,
        hasLoaded: true,
      );
      return;
    }
    state = PositionsState(
      positions: state.positions,
      totals: state.totals,
      hasLoaded: true,
      error: message,
    );
  }

  /// Closes [position] with a market order for its full quantity.
  Future<TradeActionResult<OrderResult>> squareOff(
    PaperPosition position,
  ) async {
    final token = _ref.read(authProvider).token;
    if (token == null) {
      return const TradeActionResult.failure('You are signed out.');
    }
    final clientId = _squareOffIds.putIfAbsent(position.id, newClientOrderId);
    try {
      final result = await _ref.read(paperTradingRepositoryProvider).squareOff(
            token: token,
            positionId: position.id,
            clientOrderId: clientId,
          );
      _squareOffIds.remove(position.id);
      _afterTrade(result.wallet);
      return TradeActionResult.success(result);
    } on ApiException catch (e) {
      // The server answered, so this attempt is over — the next tap is a new
      // action with a new id.
      _squareOffIds.remove(position.id);
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return const TradeActionResult.failure('You are signed out.');
      }
      if (e.statusCode == 404) {
        load(silent: true);
        return const TradeActionResult.failure(
          'This position is already closed.',
          shouldRefresh: true,
        );
      }
      return TradeActionResult.failure(OrderRejection.fromException(e).message);
    } catch (_) {
      // Unknown whether it reached the server: keep the id for the retry.
      return const TradeActionResult.failure(
        'Could not confirm. Check your connection and try again.',
      );
    }
  }

  /// Closes every open position of [segment].
  ///
  /// The server always answers 200 with one result per position; the caller
  /// shows any failed items' messages.
  Future<TradeActionResult<SquareOffAllResult>> squareOffAll(
    String segment,
  ) async {
    final token = _ref.read(authProvider).token;
    if (token == null) {
      return const TradeActionResult.failure('You are signed out.');
    }
    final clientId = _squareOffAllIds.putIfAbsent(segment, newClientOrderId);
    try {
      final result =
          await _ref.read(paperTradingRepositoryProvider).squareOffAll(
                token: token,
                segment: segment,
                clientOrderId: clientId,
              );
      _squareOffAllIds.remove(segment);
      _afterTrade(result.wallet);
      return TradeActionResult.success(result);
    } on ApiException catch (e) {
      _squareOffAllIds.remove(segment);
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return const TradeActionResult.failure('You are signed out.');
      }
      return TradeActionResult.failure(OrderRejection.fromException(e).message);
    } catch (_) {
      return const TradeActionResult.failure(
        'Could not confirm. Check your connection and try again.',
      );
    }
  }

  /// After any closing trade: update the header money, then refresh the lists
  /// that the trade changed (positions here, orders, trades and holdings).
  void _afterTrade(WalletBalances wallet) {
    if (!mounted) return;
    _ref.read(paperWalletProvider.notifier).applyBalances(wallet);
    // Cash is updated instantly above; the P&L and account value need the
    // full wallet, so re-read it quietly too.
    _ref.read(paperWalletProvider.notifier).load(silent: true);
    // Tell every open list (positions, orders, trades, holdings, ledger) to
    // reload in place.
    requestPaperTradingRefresh(_ref);
  }
}

/// The open positions and the actions on them. `autoDispose` so the screen's
/// list is dropped on leaving it.
final positionsProvider =
    StateNotifierProvider.autoDispose<PositionsNotifier, PositionsState>(
  (ref) => PositionsNotifier(ref),
);

/// The user's equity holdings (long positions only), loaded once per visit.
///
/// A `FutureProvider` is enough: it is read-only and the screen refreshes it
/// by invalidating it.
final holdingsProvider =
    FutureProvider.autoDispose<List<PaperPosition>>((ref) async {
  // Watching the refresh tick re-runs this after a trade or a realtime
  // update; a re-run keeps the old list on screen while loading.
  ref.watch(paperTradingRefreshProvider);
  final token = ref.read(authProvider).token;
  if (token == null) return const [];
  try {
    return await ref
        .read(paperTradingRepositoryProvider)
        .fetchHoldings(token: token);
  } on ApiException catch (e) {
    if (e.statusCode == 401) {
      await ref.read(authProvider.notifier).logout();
    }
    rethrow;
  }
});
