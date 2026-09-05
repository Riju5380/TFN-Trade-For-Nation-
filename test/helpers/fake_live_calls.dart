/// Test doubles for the Live Calls feature — no real network/socket touched
/// by any widget test that uses these.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/live_calls/models/live_call_model.dart';
import 'package:tfn/features/live_calls/repository/live_calls_repository.dart';

/// Canned calls returned by [FakeLiveCallsRepository]'s happy-path backlog.
final testLiveCalls = [
  LiveCall(
    id: 1,
    symbol: 'ADANIPOWER',
    exchange: 'NSE',
    segment: LiveCallSegment.equity,
    timeFrame: LiveCallTimeFrame.intraday,
    action: LiveCallAction.buy,
    entryPrice: 209.0,
    targetPrice: 225.0,
    stopLoss: 198.0,
    riskLevel: 'High',
    description: 'Momentum breakout above resistance.',
    audience: LiveCallAudience.paperTrading,
    validityType: LiveCallValidityType.today,
    status: LiveCallStatus.active,
    publishedAt: DateTime(2026, 8, 14, 9, 15),
  ),
  LiveCall(
    id: 2,
    symbol: 'NIFTY',
    segment: LiveCallSegment.options,
    timeFrame: LiveCallTimeFrame.swing,
    action: LiveCallAction.sell,
    entryPrice: 100.0,
    strikePrice: 22000,
    optionType: LiveCallOptionType.pe,
    expiryDate: DateTime(2026, 8, 28),
    audience: LiveCallAudience.all,
    validityType: LiveCallValidityType.tillDate,
    validityDate: DateTime(2026, 8, 28),
    status: LiveCallStatus.targetHit,
    publishedAt: DateTime(2026, 8, 13, 10, 0),
  ),
];

/// In-memory [LiveCallsRepository] fake. Defaults to a happy path — set
/// [fetchBacklogError] to make [fetchBacklog] throw instead. The realtime
/// stream is test-controlled via [emitCall]; nothing arrives on it unless a
/// test explicitly pushes something.
class FakeLiveCallsRepository implements LiveCallsRepository {
  /// Set to make [fetchBacklog] throw instead of succeeding.
  ApiException? fetchBacklogError;

  /// Calls returned by [fetchBacklog]'s happy path.
  List<LiveCall> calls = testLiveCalls;

  final _socketController = StreamController<LiveCall>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  /// Pushes [call] onto every active [listenForNewCalls] stream, simulating
  /// a realtime `.live.call.posted` event.
  void emitCall(LiveCall call) => _socketController.add(call);

  /// Simulates the realtime socket connecting/disconnecting, so a test can
  /// exercise [LiveCallsNotifier]'s polling fallback without a real socket.
  void setConnected(bool connected) => _connectionController.add(connected);

  @override
  Future<List<LiveCall>> fetchBacklog({required String token}) async {
    if (fetchBacklogError != null) throw fetchBacklogError!;
    return calls;
  }

  @override
  Stream<LiveCall> listenForNewCalls({
    required int userId,
    required String token,
  }) =>
      _socketController.stream;

  @override
  Stream<bool> get connectionStatus => _connectionController.stream;
}

/// Provider overrides for a test that should see [repository]'s canned Live
/// Calls data — combine with `loggedInAuthOverrides()` from `fake_auth.dart`
/// so a session token + user id exist (the provider needs both before it
/// fetches anything).
List<Override> liveCallsOverrides({FakeLiveCallsRepository? repository}) {
  return [
    liveCallsRepositoryProvider
        .overrideWithValue(repository ?? FakeLiveCallsRepository()),
  ];
}
