/// Test doubles for the Paper Trading wallet and market segments - no real
/// network touched by any widget test that uses these.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/core/realtime/reverb_socket_service.dart';
import 'package:tfn/core/storage/seen_trade_storage.dart';
import 'package:tfn/features/trading/models/segment_status_model.dart';
import 'package:tfn/features/trading/repository/chart_repository.dart';
import 'package:tfn/features/trading/repository/instruments_repository.dart';
import 'package:tfn/features/trading/repository/paper_trading_repository.dart';
import 'package:tfn/features/trading/repository/segments_repository.dart';
import 'package:tfn/features/trading/repository/watchlist_repository.dart';
import 'package:tfn/features/wallet/models/paper_wallet_model.dart';
import 'package:tfn/features/wallet/models/subscription_order_model.dart';
import 'package:tfn/features/wallet/repository/paper_wallet_repository.dart';
import 'fake_chart.dart';
import 'fake_paper_trading.dart';
import 'fake_reverb.dart';
import 'fake_watchlist.dart';

/// A wallet that is active for the next 60 days.
PaperWallet activeTestWallet() => PaperWallet(
      balance: 100000,
      isActive: true,
      quarterStart: DateTime.now().subtract(const Duration(days: 30)),
      quarterEnd: DateTime.now().add(const Duration(days: 60)),
    );

/// A wallet whose quarter ended 5 days ago.
PaperWallet expiredTestWallet() => PaperWallet(
      balance: 0,
      isActive: false,
      quarterStart: DateTime.now().subtract(const Duration(days: 95)),
      quarterEnd: DateTime.now().subtract(const Duration(days: 5)),
    );

/// In-memory [PaperWalletRepository]. Defaults to an ACTIVE wallet so the
/// Market tab is reachable in every existing test; set [wallet] to something
/// else to test the gate, or an `*Error` field to make a call throw.
class FakePaperWalletRepository implements PaperWalletRepository {
  /// What [fetchWallet] returns, and what [verifySubscription] returns after
  /// it succeeds.
  PaperWallet wallet;

  /// What [verifySubscription] returns on success (an active wallet).
  PaperWallet walletAfterVerify;

  /// Set to make [fetchWallet] throw (any object, e.g. an `ApiException`).
  Object? fetchError;

  /// Set to make [subscribe] throw.
  Object? subscribeError;

  /// Set to make [verifySubscription] throw. Cleared by the test to simulate
  /// "the network came back".
  Object? verifyError;

  /// How many times each call ran - lets tests assert "verify retried,
  /// subscribe NOT called again".
  int fetchCalls = 0;
  int subscribeCalls = 0;
  int verifyCalls = 0;

  /// Constructs the fake. Defaults: active wallet, everything succeeds.
  FakePaperWalletRepository(
      {PaperWallet? wallet, PaperWallet? walletAfterVerify})
      : wallet = wallet ?? activeTestWallet(),
        walletAfterVerify = walletAfterVerify ?? activeTestWallet();

  @override
  Future<PaperWallet> fetchWallet({required String token}) async {
    fetchCalls++;
    if (fetchError != null) throw fetchError!;
    return wallet;
  }

  @override
  Future<SubscriptionOrder> subscribe({required String token}) async {
    subscribeCalls++;
    if (subscribeError != null) throw subscribeError!;
    return const SubscriptionOrder(
      paymentId: 42,
      orderId: 'order_test123',
      amount: 999,
      currency: 'INR',
      key: 'rzp_test_key',
    );
  }

  @override
  Future<PaperWallet> verifySubscription(
    int paymentId, {
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String token,
  }) async {
    verifyCalls++;
    if (verifyError != null) throw verifyError!;
    wallet = walletAfterVerify;
    return walletAfterVerify;
  }
}

/// Builds one [SegmentStatus] for tests. Open and enabled unless told
/// otherwise.
SegmentStatus testSegment(
  String key, {
  bool enabled = true,
  bool isOpen = true,
}) {
  return SegmentStatus(
    key: key,
    label: key,
    enabled: enabled,
    isOpen: isOpen,
    closedReason: isOpen ? null : (enabled ? 'outside_hours' : 'disabled'),
  );
}

/// Every segment enabled and open, prices live - the default for tests that
/// just need all the Market tabs to exist.
SegmentsInfo allSegmentsEnabled() => SegmentsInfo(
      segments: [
        testSegment('equity'),
        testSegment('futures'),
        testSegment('options'),
        testSegment('commodity'),
        testSegment('ipo'),
      ],
    );

/// In-memory [SegmentsRepository]. Defaults to every segment enabled; set
/// [info] to test hidden tabs / closed badges / paused prices, or [error] to
/// make the fetch fail.
class FakeSegmentsRepository implements SegmentsRepository {
  /// What [fetchSegments] returns.
  SegmentsInfo info;

  /// Set to make [fetchSegments] throw.
  Object? error;

  /// Constructs the fake.
  FakeSegmentsRepository({SegmentsInfo? info})
      : info = info ?? allSegmentsEnabled();

  @override
  Future<SegmentsInfo> fetchSegments({required String token}) async {
    if (error != null) throw error!;
    return info;
  }
}

/// Overrides for tests: swaps the real wallet and segments repositories for
/// fakes. Defaults to an ACTIVE wallet and EVERY segment enabled. Combine with
/// `loggedInAuthOverrides()`.
List<Override> paperWalletOverrides({
  FakePaperWalletRepository? repository,
  FakeSegmentsRepository? segments,
  InstrumentsRepository? instruments,
  PaperTradingRepository? trading,
  ReverbSocketService? socket,
  WatchlistRepository? watchlist,
  ChartRepository? chart,
  SeenTradeStorage? seenTrades,
}) {
  return [
    paperWalletRepositoryProvider
        .overrideWithValue(repository ?? FakePaperWalletRepository()),
    segmentsRepositoryProvider
        .overrideWithValue(segments ?? FakeSegmentsRepository()),
    instrumentsRepositoryProvider
        .overrideWithValue(instruments ?? FakeInstrumentsRepository()),
    paperTradingRepositoryProvider
        .overrideWithValue(trading ?? FakePaperTradingRepository()),
    chartRepositoryProvider.overrideWithValue(chart ?? FakeChartRepository()),
    watchlistRepositoryProvider
        .overrideWithValue(watchlist ?? FakeWatchlistRepository()),
    // The system-close notice remembers the last trade it showed.
    seenTradeStorageProvider
        .overrideWithValue(seenTrades ?? FakeSeenTradeStorage()),
    // The Market gate listens for order updates; never open a real socket.
    reverbSocketServiceProvider
        .overrideWithValue(socket ?? FakeReverbSocketService()),
  ];
}

/// In-memory [SeenTradeStorage]: starts empty (so the first system-close check
/// only sets a baseline) and records what was saved.
class FakeSeenTradeStorage implements SeenTradeStorage {
  /// The remembered highest trade id per user id.
  final Map<int, int> saved = {};

  /// Constructs the fake, optionally pre-filled to simulate an earlier run.
  FakeSeenTradeStorage({Map<int, int>? initial}) {
    if (initial != null) saved.addAll(initial);
  }

  @override
  Future<int?> readLastSeen(int userId) async => saved[userId];

  @override
  Future<void> saveLastSeen(int userId, int tradeId) async {
    saved[userId] = tradeId;
  }
}
