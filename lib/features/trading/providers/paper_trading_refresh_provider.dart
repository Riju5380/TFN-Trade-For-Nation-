import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A counter that means "the trading data on the server has probably changed —
/// reload what is on screen".
///
/// WHY a counter instead of invalidating each list: invalidating a provider
/// throws its state away, so a list the user is looking at would flash back to
/// a spinner. Instead every open list (orders, trades, ledger, positions,
/// holdings) *listens* to this counter and refreshes itself in place, keeping
/// its rows on screen until the new ones arrive. A list that is not open does
/// nothing and simply loads fresh data the next time it is opened.
///
/// Bump it with [requestPaperTradingRefresh] after the user trades, and when a
/// realtime `order.updated` event arrives.
final paperTradingRefreshProvider = StateProvider<int>((ref) => 0);

/// Asks every open trading list to reload (see [paperTradingRefreshProvider]).
void requestPaperTradingRefresh(Ref ref) {
  // Reading the notifier and bumping the value tells every listener.
  final notifier = ref.read(paperTradingRefreshProvider.notifier);
  notifier.state = notifier.state + 1;
}
