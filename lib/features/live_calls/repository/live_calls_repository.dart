/// Repository layer for the Live Calls feature.
///
/// Per ARCHITECTURE.md, the `repository/` layer is the only place that talks
/// to the backend/API — screens and providers go through
/// [LiveCallsRepository] and never call [ApiClient] directly. Unlike every
/// other feature's repository, this one also owns the realtime half
/// (`BACKEND_API_STATUS.md` §11) via [ReverbSocketService] — a call can
/// arrive from either the REST backlog or the socket, so both paths live
/// behind the same interface.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/realtime/reverb_socket_service.dart';
import '../models/live_call_model.dart';

/// Everything the Live Calls screen needs from the backend.
abstract class LiveCallsRepository {
  /// `GET /live-calls` (§4/§5.27) — the full backlog this account currently
  /// qualifies for, newest-published first. Call once on app start/resume;
  /// never poll this on a timer, [listenForNewCalls] covers anything posted
  /// while connected.
  Future<List<LiveCall>> fetchBacklog({required String token});

  /// Subscribes to this user's private Reverb channel and streams every
  /// [LiveCall] posted while connected (§6). [userId] is the current user's
  /// numeric id (`GET /user`); [token] authenticates the channel
  /// subscription via `POST /broadcasting/auth`.
  Stream<LiveCall> listenForNewCalls({
    required int userId,
    required String token,
  });

  /// Emits `true`/`false` as the realtime socket connects/disconnects — see
  /// [ReverbSocketService.connectionStatus]. Drives a polling fallback so
  /// the feed keeps updating even if the socket can't stay connected.
  Stream<bool> get connectionStatus;
}

/// The realtime event sent when a Live Call is published, on the channel
/// `private-live-calls.user.{userId}`.
///
/// It is bound under its PLAIN name. The docs write it with a leading dot
/// (`.live.call.posted`), but that dot is only a Laravel Echo (JavaScript)
/// convention — Echo strips it before binding. A plain Pusher-protocol client
/// like ours binds the string exactly as given, so a dotted name matches
/// nothing and the event is silently never received.
const String liveCallPostedEvent = 'live.call.posted';

/// Real [LiveCallsRepository] implementation, calling the backend via
/// [ApiClient] for the backlog and [ReverbSocketService] for realtime.
class ApiLiveCallsRepository implements LiveCallsRepository {
  final ApiClient _client;
  final ReverbSocketService _socket;

  /// Constructs an [ApiLiveCallsRepository].
  ApiLiveCallsRepository(this._client, this._socket);

  @override
  Future<List<LiveCall>> fetchBacklog({required String token}) async {
    final json = await _client.get('/live-calls', token: token);
    final data = json['data'] as List<dynamic>;
    return data
        .map((item) => LiveCall.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Stream<LiveCall> listenForNewCalls({
    required int userId,
    required String token,
  }) {
    return _socket
        .listenToPrivateChannel(
          channelName: 'live-calls.user.$userId',
          eventName: liveCallPostedEvent,
          token: token,
        )
        .map(LiveCall.fromJson);
  }

  @override
  Stream<bool> get connectionStatus => _socket.connectionStatus;
}

/// Provider exposing the [LiveCallsRepository] the app should use.
///
/// Overridden with a fake in widget tests so they don't hit the real
/// network/socket — see `test/helpers/fake_live_calls.dart`.
final liveCallsRepositoryProvider = Provider<LiveCallsRepository>((ref) {
  return ApiLiveCallsRepository(
    ref.watch(apiClientProvider),
    ref.watch(reverbSocketServiceProvider),
  );
});
