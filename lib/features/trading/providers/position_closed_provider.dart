import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/realtime/reverb_socket_service.dart';
import '../../../core/storage/seen_trade_storage.dart';
import '../../../core/widgets/app_messenger.dart';
import '../../auth/providers/auth_provider.dart';
import '../../wallet/providers/paper_wallet_provider.dart';
import '../models/paper_trade_model.dart';
import '../models/position_closed_model.dart';
import '../repository/paper_trading_repository.dart';
import 'paper_trading_realtime_provider.dart';
import 'paper_trading_refresh_provider.dart';

/// The realtime event sent when the system closes a position
/// (docs/paper-trading PHASE_3 §4).
///
/// On the wire it is exactly `position.closed`; the leading dot in the docs is
/// only for Laravel Echo (see [orderUpdatedEvent] for why a Pusher client must
/// use the plain name). It arrives on the same private user channel as
/// `order.updated`, just after it.
const String positionClosedEvent = 'position.closed';

/// The trade `source` values that mean "the system closed this for you".
const List<String> systemCloseSources = ['auto_square_off', 'expiry'];

/// Holds the notices to show about positions the system closed, newest first,
/// until the user dismisses them (PHASE_3 §6.5).
///
/// Two routes feed it, and both give the same notice: the live
/// `position.closed` event ([onEvent]) and, when the app opens, the trades list
/// ([checkMissed]) for a user who was offline when it happened.
class PositionClosedNotifier extends StateNotifier<List<PositionClosedNotice>> {
  final Ref _ref;
  final int _userId;

  /// The highest system trade id already shown (also kept on the device).
  int _lastSeen = 0;

  /// Constructs the notifier for [_userId].
  PositionClosedNotifier(this._ref, this._userId) : super(const []);

  /// Handles one live `position.closed` event: show it, announce it, and
  /// refresh the money and positions (they just changed).
  void onEvent(PositionClosedNotice notice) {
    if (!_add(notice)) return;
    showAppMessage(notice.message);
    _ref.read(paperWalletProvider.notifier).load(silent: true);
    requestPaperTradingRefresh(_ref);
  }

  /// Looks for system closes the app has not shown yet, using the trades list.
  ///
  /// The very first check for a user only sets a baseline (the newest id
  /// already there) and shows nothing — otherwise an old account would be
  /// greeted with a pile of ancient notices. Later checks show every newer
  /// trade. Any failure is ignored: the live event is the main route and this
  /// is a safety net.
  Future<void> checkMissed() async {
    try {
      final token = _ref.read(authProvider).token;
      if (token == null) return;
      final storage = _ref.read(seenTradeStorageProvider);
      final stored = await storage.readLastSeen(_userId);
      final repository = _ref.read(paperTradingRepositoryProvider);

      final trades = <PaperTrade>[];
      for (final source in systemCloseSources) {
        final page = await repository.fetchTrades(token: token, source: source);
        trades.addAll(page.items);
      }
      if (!mounted) return;
      final newest = trades.fold<int>(0, (m, t) => t.id > m ? t.id : m);

      if (stored == null) {
        _lastSeen = newest;
        await storage.saveLastSeen(_userId, newest);
        return;
      }
      _lastSeen = stored;
      final fresh = trades.where((t) => t.id > stored).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      for (final trade in fresh) {
        _add(PositionClosedNotice.fromTrade(trade));
      }
    } catch (_) {
      // A safety net must never crash the app.
    }
  }

  /// Adds [notice] unless it is already shown, and remembers its trade id.
  /// Returns whether it was new.
  bool _add(PositionClosedNotice notice) {
    if (notice.tradeId != 0 && state.any((n) => n.tradeId == notice.tradeId)) {
      return false;
    }
    state = [notice, ...state];
    if (notice.tradeId > _lastSeen) {
      _lastSeen = notice.tradeId;
      unawaited(
        _ref.read(seenTradeStorageProvider).saveLastSeen(_userId, _lastSeen),
      );
    }
    return true;
  }

  /// Clears every notice ("Dismiss"). The remembered trade id stays, so they
  /// do not come back on the next app open.
  void dismiss() => state = const [];
}

/// The notices about positions the system closed, for the whole app session.
///
/// Watched by the Market gate once the wallet is active. It subscribes to the
/// user's private channel for `position.closed`, checks the trades list on
/// start and after every re-connect (events sent while offline are not
/// replayed), and starts over if a different user logs in.
final positionClosedProvider =
    StateNotifierProvider<PositionClosedNotifier, List<PositionClosedNotice>>(
        (ref) {
  final token = ref.watch(authProvider.select((auth) => auth.token));
  final userId = ref.watch(authProvider.select((auth) => auth.user?.id));
  if (token == null || userId == null) {
    // Signed out: an inert notifier with no notices and no subscription.
    return PositionClosedNotifier(ref, 0);
  }

  final notifier = PositionClosedNotifier(ref, userId);
  final socket = ref.watch(reverbSocketServiceProvider);

  final events = socket
      .listenToPrivateChannel(
    channelName: orderUpdatesChannel(userId),
    eventName: positionClosedEvent,
    token: token,
  )
      .listen((payload) {
    // A malformed event must never crash the app: skip it.
    try {
      notifier.onEvent(PositionClosedNotice.fromJson(payload));
    } catch (_) {}
  });
  ref.onDispose(events.cancel);

  var wasDown = false;
  final connection = socket.connectionStatus.listen((connected) {
    if (!connected) {
      wasDown = true;
    } else if (wasDown) {
      wasDown = false;
      notifier.checkMissed();
    }
  });
  ref.onDispose(connection.cancel);

  notifier.checkMissed();
  return notifier;
});
