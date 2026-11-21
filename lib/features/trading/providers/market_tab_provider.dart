import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Market screen's sub-tabs, in display order:
/// Watchlist · Equity · Futures · Options · Commodity · IPOs
/// (docs/paper-trading/README.md §3).
///
/// WHY names instead of numbers: the server decides which tabs exist (see
/// `enabledMarketTabsProvider`), so a tab's position changes. Identifying a
/// tab by its name means a request like "open IPOs" cannot land on the wrong
/// tab when another one is hidden.
enum MarketTabKey {
  /// The user's starred instruments. Always shown.
  watchlist('Watchlist', null),

  /// Cash equity. Shown when the `equity` segment is enabled.
  equity('Equity', 'equity'),

  /// Futures. Shown when the `futures` segment is enabled.
  futures('Futures', 'futures'),

  /// Options. Shown when the `options` segment is enabled.
  options('Options', 'options'),

  /// Commodity (MCX). Shown when the `commodity` segment is enabled.
  commodity('Commodity', 'commodity'),

  /// IPOs. Shown when the server lists an enabled `ipo` segment.
  ipo('IPOs', 'ipo');

  /// Text shown on the tab.
  final String label;

  /// The matching key in `GET /segments`, or `null` for Watchlist (which has
  /// no segment — it is always available).
  final String? segmentKey;

  const MarketTabKey(this.label, this.segmentKey);
}

/// Holds a pending request to switch the Market screen's active sub-tab from
/// outside it (e.g. a Home shortcut to IPOs). `null` means no pending request.
///
/// The Market screen consumes the request and resets it to `null`, so asking
/// for the same tab twice in a row still triggers a fresh jump — a
/// `StateProvider` only notifies listeners when the value actually changes.
/// If the requested tab is currently hidden, the request is ignored.
final marketTabRequestProvider = StateProvider<MarketTabKey?>((ref) => null);
