/// A test double for the watchlist API - no real network is touched.
library;

import 'dart:async';

import 'package:tfn/features/trading/models/instrument_model.dart';
import 'package:tfn/features/trading/models/watchlist_item_model.dart';
import 'package:tfn/features/trading/repository/watchlist_repository.dart';

import 'fake_paper_trading.dart';

/// Builds a watchlist row for [instrument], as the server would list it.
WatchlistItem testWatchlistItem(int rowId, Instrument instrument) {
  return WatchlistItem(
    id: rowId,
    instrumentId: instrument.id!,
    instrument: instrument,
  );
}

/// In-memory [WatchlistRepository]. Starts empty; set [items] to preload it,
/// the `*Error` fields to make a call throw, and [addGate] to hold an add
/// open so a test can look at the optimistic state before the server answers.
class FakeWatchlistRepository implements WatchlistRepository {
  /// What the "server" currently has.
  List<WatchlistItem> items;

  /// The limit reported by the server.
  int maxSize;

  /// Set to make [fetchWatchlist] / [add] / [remove] throw.
  Object? fetchError;
  Object? addError;
  Object? removeError;

  /// While set, [add] waits for it to complete before answering.
  Completer<void>? addGate;

  /// How many times each call ran, and the ids they were given.
  int fetchCalls = 0;
  final List<int> adds = [];
  final List<int> removes = [];

  int _nextRowId = 100;

  /// Constructs the fake (empty by default).
  FakeWatchlistRepository({List<WatchlistItem>? items, this.maxSize = 50})
      : items = items ?? [];

  @override
  Future<WatchlistResult> fetchWatchlist({required String token}) async {
    fetchCalls++;
    if (fetchError != null) throw fetchError!;
    return WatchlistResult(items: List.of(items), maxSize: maxSize);
  }

  @override
  Future<WatchlistItem> add({
    required String token,
    required int instrumentId,
  }) async {
    adds.add(instrumentId);
    if (addGate != null) await addGate!.future;
    if (addError != null) throw addError!;
    final existing = items.where((i) => i.instrumentId == instrumentId);
    if (existing.isNotEmpty) return existing.first;
    // Like the real server, answer with the actual share (the ones the fake
    // instruments list also shows), not an invented one.
    final known = {
      101: testEquity(101, 'RELIANCE', price: 2874.30),
      102: testEquity(102, 'TCS', price: 4100),
    };
    final item = testWatchlistItem(
      _nextRowId++,
      known[instrumentId] ?? testEquity(instrumentId, 'INST$instrumentId'),
    );
    items = [...items, item];
    return item;
  }

  @override
  Future<void> remove({
    required String token,
    required int instrumentId,
  }) async {
    removes.add(instrumentId);
    if (removeError != null) throw removeError!;
    items = items.where((i) => i.instrumentId != instrumentId).toList();
  }
}
