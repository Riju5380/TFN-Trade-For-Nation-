import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/paper_trade_model.dart';
import '../repository/paper_trading_repository.dart';
import 'paged_list_notifier.dart';

/// The date range the Trades screen filters by. Both ends are optional and
/// inclusive; `to` must not be before `from` (the date picker guarantees it).
///
/// A record is the provider's family key — records compare by value, so the
/// same range reuses one loaded list.
typedef TradesFilter = ({DateTime? from, DateTime? to});

/// The executed trades, newest first, for a [TradesFilter].
///
/// The date range is sent as `YYYY-MM-DD` (IST, inclusive) by the repository.
final tradesProvider = StateNotifierProvider.autoDispose.family<
    PagedListNotifier<PaperTrade>, PagedState<PaperTrade>, TradesFilter>(
  (ref, filter) => PagedListNotifier<PaperTrade>(
    ref,
    (token, page) => ref.read(paperTradingRepositoryProvider).fetchTrades(
          token: token,
          from: filter.from,
          to: filter.to,
          page: page,
        ),
  ),
);
