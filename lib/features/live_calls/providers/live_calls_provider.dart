/// Riverpod provider for the Live Calls feature.
///
/// Replaces the Phase 1 static mock feed with a real backend-backed one:
/// one REST fetch for the backlog (`GET /live-calls`), plus a live socket
/// subscription for anything posted afterward — see
/// `BACKEND_API_STATUS.md` §9 and §11's recommended integration flow. There is
/// no client-side access gate anymore — the backend's `audience` field
/// (§5) means an ineligible user simply never receives a given call, rather
/// than the whole feed being locked behind a switch.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/live_call_model.dart';
import '../repository/live_calls_repository.dart';

/// The Live Calls feed's current state.
class LiveCallsState {
  /// Calls loaded so far — the REST backlog plus anything prepended by a
  /// realtime event, newest first.
  final List<LiveCall> calls;

  /// True while the initial backlog fetch (or a refresh) is in flight.
  final bool isLoading;

  /// The most recent backlog-fetch error message, or `null`.
  final String? error;

  /// True once a realtime call has arrived that the user hasn't opened the
  /// Live Calls screen to see yet — drives the small notification badge on
  /// the Home quick action and the Market top bar shortcut. Never set by
  /// the initial backlog fetch, only by [LiveCallsNotifier._subscribeRealtime].
  final bool hasUnseenCall;

  /// Constructs a [LiveCallsState].
  const LiveCallsState({
    this.calls = const [],
    this.isLoading = false,
    this.error,
    this.hasUnseenCall = false,
  });

  /// Copies this state, replacing only the fields passed in. Pass
  /// [clearError] `true` to explicitly reset it to `null`.
  LiveCallsState copyWith({
    List<LiveCall>? calls,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool? hasUnseenCall,
  }) {
    return LiveCallsState(
      calls: calls ?? this.calls,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      hasUnseenCall: hasUnseenCall ?? this.hasUnseenCall,
    );
  }
}

/// [StateNotifier] managing [LiveCallsState] — the Live Calls screen watches
/// this instead of calling [LiveCallsRepository] directly.
class LiveCallsNotifier extends StateNotifier<LiveCallsState> {
  final LiveCallsRepository _repository;
  final Ref _ref;
  StreamSubscription<LiveCall>? _socketSubscription;
  StreamSubscription<bool>? _connectionSubscription;

  /// Non-null while the socket is down and we're polling `GET /live-calls`
  /// on a timer as a fallback (§6.2a / §6.6 step 5) — `null` whenever the
  /// socket is connected.
  Timer? _pollTimer;

  /// Constructs a [LiveCallsNotifier] and immediately loads the backlog,
  /// then opens the realtime socket per §6.6's recommended flow.
  LiveCallsNotifier(this._repository, this._ref)
      : super(const LiveCallsState()) {
    _loadAndConnect();
  }

  Future<void> _loadAndConnect() async {
    final auth = _ref.read(authProvider);
    final token = auth.token;
    final userId = auth.user?.id;
    if (token == null || userId == null) return;

    await _fetchBacklog(token);
    _subscribeRealtime(userId: userId, token: token);
  }

  Future<void> _fetchBacklog(String token) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final calls = await _repository.fetchBacklog(token: token);
      state = state.copyWith(calls: calls, isLoading: false);
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    }
  }

  /// Listens for `.live.call.posted` events and prepends each one — a
  /// realtime call is always newly published, never something already in
  /// the backlog fetch above (§6.5). Also raises [LiveCallsState.hasUnseenCall]
  /// so the badge appears wherever Live Calls is reachable, even if the
  /// user is elsewhere in the app when it arrives.
  void _subscribeRealtime({required int userId, required String token}) {
    _socketSubscription?.cancel();
    _socketSubscription = _repository
        .listenForNewCalls(userId: userId, token: token)
        .listen((call) {
      state = state.copyWith(
        calls: [call, ...state.calls],
        hasUnseenCall: true,
      );
    });

    _connectionSubscription?.cancel();
    _connectionSubscription =
        _repository.connectionStatus.listen((connected) {
      if (connected) {
        _stopPolling(refetch: token);
      } else {
        _startPolling(token);
      }
    });
  }

  /// Starts polling the backlog every 60s while the socket is down — the
  /// socket has no "replay missed events" feature, so this is the only way
  /// the feed keeps updating during an outage (§6.2a point 5). No-op if a
  /// poll is already running.
  void _startPolling(String token) {
    _pollTimer ??= Timer.periodic(
      const Duration(seconds: 60),
      (_) => _fetchBacklog(token),
    );
  }

  /// Stops the polling fallback. If it was actually running (i.e. we were
  /// genuinely recovering from an outage, not just the very first connect),
  /// does one last backlog fetch first — the §6.6 step-4 "re-fetch once
  /// before resuming the listener" rule, catching anything published while
  /// disconnected.
  void _stopPolling({required String refetch}) {
    if (_pollTimer == null) return;
    _pollTimer?.cancel();
    _pollTimer = null;
    _fetchBacklog(refetch);
  }

  /// Re-fetches the backlog — used for pull-to-refresh, and per §6.6 step 4
  /// this is also the correct move after reconnecting from a dropped
  /// connection, since the socket has no "replay missed events" feature.
  Future<void> refresh() async {
    final token = _ref.read(authProvider).token;
    if (token != null) await _fetchBacklog(token);
  }

  /// Clears [LiveCallsState.hasUnseenCall] — called once the user actually
  /// opens the Live Calls screen. Skips the state update entirely when
  /// there's nothing to clear, so opening the screen repeatedly doesn't
  /// trigger pointless rebuilds of every badge listener.
  void markSeen() {
    if (state.hasUnseenCall) state = state.copyWith(hasUnseenCall: false);
  }

  @override
  void dispose() {
    _socketSubscription?.cancel();
    _connectionSubscription?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }
}

/// Provider exposing the Live Calls feed's [LiveCallsState] and
/// [LiveCallsNotifier].
final liveCallsProvider =
    StateNotifierProvider<LiveCallsNotifier, LiveCallsState>((ref) {
  return LiveCallsNotifier(ref.watch(liveCallsRepositoryProvider), ref);
});
