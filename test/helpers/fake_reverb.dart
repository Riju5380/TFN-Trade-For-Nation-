/// A test double for the realtime socket - no real WebSocket is ever opened.
///
/// Tests push events with [emit] and flip the connection with [setConnected],
/// and read [subscriptions] to check what the app subscribed to.
library;

import 'dart:async';

import 'package:tfn/core/realtime/reverb_socket_service.dart';

/// In-memory [ReverbSocketService].
class FakeReverbSocketService implements ReverbSocketService {
  final Map<String, StreamController<Map<String, dynamic>>> _channels = {};
  final StreamController<bool> _connection = StreamController<bool>.broadcast();

  /// Every `channel|event` the app subscribed to, in order.
  final List<String> subscriptions = [];

  StreamController<Map<String, dynamic>> _controllerFor(String key) =>
      _channels.putIfAbsent(
        key,
        () => StreamController<Map<String, dynamic>>.broadcast(),
      );

  @override
  Stream<Map<String, dynamic>> listenToPrivateChannel({
    required String channelName,
    required String eventName,
    required String token,
  }) {
    final key = '$channelName|$eventName';
    subscriptions.add(key);
    return _controllerFor(key).stream;
  }

  /// Delivers [payload] to everyone listening to [event] on [channel].
  void emit(String channel, String event, Map<String, dynamic> payload) {
    _controllerFor('$channel|$event').add(payload);
  }

  /// Tells listeners the socket connected (`true`) or dropped (`false`).
  void setConnected(bool connected) => _connection.add(connected);

  @override
  Stream<bool> get connectionStatus => _connection.stream;

  @override
  void disconnect() {}
}
