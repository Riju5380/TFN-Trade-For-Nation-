import 'paged_instruments_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/realtime/reverb_socket_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'live_instruments_provider.dart';
import 'price_store_provider.dart';
import 'watchlist_provider.dart';

/// The realtime channel carrying one segment's price changes
/// (docs/paper-trading/PHASE_1 §4).
String priceChannel(String segment) => 'paper-trading.prices.$segment';

/// The event name on [priceChannel]. Plain, without the leading dot the docs
/// show for Laravel Echo (a Pusher-protocol client matches the exact name —
/// see `orderUpdatedEvent` for how that was found).
const String pricesUpdatedEvent = 'prices.updated';

/// Streams one segment's live prices into [priceStoreProvider] for as long as
/// it is watched.
///
/// Watch it from a screen that shows prices (the Market gate does, for every
/// enabled segment) — it subscribes to the private channel then, and
/// unsubscribes when no longer watched ("subscribe on screen enter,
/// unsubscribe on leave", PHASE_1 §7).
///
/// If the socket drops and comes back, ticks were missed, so the store is
/// emptied and the lists that hold REST prices reload; the next ticks then
/// lay over fresh data.
final priceFeedProvider =
    Provider.autoDispose.family<void, String>((ref, segment) {
  final token = ref.watch(authProvider.select((auth) => auth.token));
  if (token == null) return;

  final socket = ref.watch(reverbSocketServiceProvider);

  final ticks = socket
      .listenToPrivateChannel(
    channelName: priceChannel(segment),
    eventName: pricesUpdatedEvent,
    token: token,
  )
      .listen((payload) {
    // A malformed message must never crash the app: skip it.
    try {
      ref.read(priceStoreProvider.notifier).applyMessage(payload);
    } catch (e, st) {
      debugPrint('PRICE FEED ERROR: $e');
      debugPrint('$st');
    }
  });
  ref.onDispose(ticks.cancel);

  // Only a RE-connect (down, then up again) means something was missed.
  var wasDown = false;
  final connection = socket.connectionStatus.listen((connected) {
    if (!connected) {
      wasDown = true;
    } else if (wasDown) {
      wasDown = false;
      ref.read(priceStoreProvider.notifier).clear();
      ref.invalidate(liveInstrumentsProvider);
      ref.invalidate(pagedInstrumentsProvider);
      ref.read(watchlistProvider.notifier).load(silent: true);
    }
  });
  ref.onDispose(connection.cancel);
});
