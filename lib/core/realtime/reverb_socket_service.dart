/// Wraps the `pusher_client_socket` plugin so the rest of the app never
/// touches its callback-based API directly — mirrors
/// `core/payments/razorpay_checkout_service.dart`'s "wrap a third-party SDK"
/// shape.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pusher_client_socket/pusher_client_socket.dart';
import 'reverb_config.dart';

/// Subscribes to a private, per-user Reverb (Pusher-protocol) channel and
/// streams decoded event payloads.
///
/// This is generic infrastructure, not Live-Calls-specific — per
/// `docs/LIVE_CALLS_GUIDE.md` §9, Community Chat is expected to reuse this
/// same Reverb server once it's built, so nothing here should assume a
/// particular channel/event naming.
///
/// An interface (rather than a concrete class) so widget tests can override
/// [reverbSocketServiceProvider] with a fake instead of touching the real
/// WebSocket/platform networking — see `test/helpers/fake_live_calls.dart`.
abstract class ReverbSocketService {
  /// Subscribes to the private channel [channelName] (without the
  /// `private-` prefix — the underlying client adds that automatically),
  /// authenticating the subscription with [token] via
  /// `POST /broadcasting/auth`, and returns a broadcast stream of decoded
  /// JSON payloads for every [eventName] received on that channel. Connects
  /// the underlying socket on first use.
  Stream<Map<String, dynamic>> listenToPrivateChannel({
    required String channelName,
    required String eventName,
    required String token,
  });

  /// Emits `true` whenever the underlying socket connects/reconnects and
  /// `false` on any disconnect. Used to drive a polling fallback for
  /// `GET /live-calls` while realtime delivery is unavailable
  /// (`docs/LIVE_CALLS_GUIDE.md` §6.2a / §6.6 step 5).
  Stream<bool> get connectionStatus;

  /// Disconnects the socket and releases all channel subscriptions — call
  /// when realtime updates are no longer needed (e.g. on logout).
  void disconnect();
}

/// Real [ReverbSocketService] backed by the `pusher_client_socket` plugin.
class PusherReverbSocketService implements ReverbSocketService {
  PusherClient? _client;
  final _connectionStatusController = StreamController<bool>.broadcast();

  /// Lazily creates and connects the underlying [PusherClient] the first
  /// time a channel is subscribed to, reusing it for every later
  /// subscription so only one socket connection is ever open at once.
  PusherClient _clientFor(String token) {
    return _client ??= (PusherClient(
      options: PusherOptions(
        key: ReverbConfig.key,
        host: ReverbConfig.host,
        wsPort: ReverbConfig.wsPort,
        wssPort: ReverbConfig.wssPort,
        encrypted: ReverbConfig.encrypted,
        autoConnect: false,
        authOptions: PusherAuthOptions(
          ReverbConfig.authEndpoint,
          headers: () async => {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      ),
    )
      ..onConnectionStateChange(
        (state) => _connectionStatusController
            .add(state is Connected || state is Reconnected),
      )
      ..connect());
  }

  @override
  Stream<bool> get connectionStatus => _connectionStatusController.stream;

  @override
  Stream<Map<String, dynamic>> listenToPrivateChannel({
    required String channelName,
    required String eventName,
    required String token,
  }) {
    final controller = StreamController<Map<String, dynamic>>.broadcast();
    final channel = _clientFor(token).private(channelName, subscribe: true);

    channel.bind(eventName, (dynamic data) {
      if (data is Map) {
        controller.add(Map<String, dynamic>.from(data));
      }
    });

    controller.onCancel = channel.unsubscribe;
    return controller.stream;
  }

  @override
  void disconnect() {
    _client?.disconnect();
    _client = null;
  }
}

/// Provider exposing the [ReverbSocketService] the app should use.
///
/// Overridden with a fake in widget tests.
final reverbSocketServiceProvider = Provider<ReverbSocketService>(
  (ref) => PusherReverbSocketService(),
);
