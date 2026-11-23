import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/network/api_client.dart';
import 'package:tfn/features/community_chat/models/chat_message_model.dart';
import 'package:tfn/features/community_chat/repository/community_chat_repository.dart';
import 'package:tfn/features/live_calls/repository/live_calls_repository.dart';
import 'helpers/fake_reverb.dart';

/// Tests that Live Calls and Community Chat bind the realtime events under
/// their PLAIN names.
///
/// The backend sends `live.call.posted`, `chat.message.sent`,
/// `chat.message.hidden` and `chat.message.unhidden` exactly like that. A
/// Pusher-protocol client binds the string as given, so the old dotted names
/// (`.live.call.posted`, …) matched nothing and these features only ever
/// worked through their polling fallback.
void main() {
  group('Live Calls', () {
    test('subscribes to live-calls.user.{id} under the plain event name', () {
      final socket = FakeReverbSocketService();
      final repo = ApiLiveCallsRepository(ApiClient(), socket);

      final sub = repo.listenForNewCalls(userId: 3, token: 't').listen((_) {});

      expect(socket.subscriptions, ['live-calls.user.3|live.call.posted']);
      expect(liveCallPostedEvent, isNot(startsWith('.')));
      sub.cancel();
    });

    test('a pushed live call arrives as a LiveCall', () async {
      final socket = FakeReverbSocketService();
      final repo = ApiLiveCallsRepository(ApiClient(), socket);

      final future = repo.listenForNewCalls(userId: 3, token: 't').first;
      socket.emit('live-calls.user.3', 'live.call.posted', {
        'id': 42,
        'symbol': 'RELIANCE',
        'exchange': 'NSE',
        'segment': 'equity',
        'time_frame': 'intraday',
        'action': 'buy',
        'entry_price': '2874.30',
        'target_price': '2900.00',
        'stop_loss': '2860.00',
        'strike_price': null,
        'option_type': null,
        'expiry_date': null,
        'risk_level': 'medium',
        'description': 'Test call',
        'chart_image_url': null,
        'audience': 'all',
        'validity_type': 'today',
        'validity_date': null,
        'status': 'active',
        'published_at': '2026-11-23T07:30:00Z',
      });

      final call = await future;
      expect(call.id, 42);
      expect(call.symbol, 'RELIANCE');
      expect(call.entryPrice, 2874.30);
    });

    test('the old dotted name no longer matches anything', () async {
      final socket = FakeReverbSocketService();
      final repo = ApiLiveCallsRepository(ApiClient(), socket);
      var received = 0;
      final sub = repo
          .listenForNewCalls(userId: 3, token: 't')
          .listen((_) => received++);

      socket.emit('live-calls.user.3', '.live.call.posted', {'id': 1});
      await Future<void>.delayed(Duration.zero);

      expect(received, 0);
      sub.cancel();
    });
  });

  group('Community Chat', () {
    test('subscribes to community-chat.user.{id} for the three plain events',
        () {
      final socket = FakeReverbSocketService();
      final repo = ApiCommunityChatRepository(ApiClient(), socket);

      final sub = repo.listenForEvents(userId: 3, token: 't').listen((_) {});

      expect(socket.subscriptions, [
        'community-chat.user.3|chat.message.sent',
        'community-chat.user.3|chat.message.hidden',
        'community-chat.user.3|chat.message.unhidden',
      ]);
      for (final name in [
        chatMessageSentEvent,
        chatMessageHiddenEvent,
        chatMessageUnhiddenEvent,
      ]) {
        expect(name, isNot(startsWith('.')));
      }
      sub.cancel();
    });

    test(
        'sent, hidden and unhidden events arrive as the right ChatRealtimeEvent',
        () async {
      final socket = FakeReverbSocketService();
      final repo = ApiCommunityChatRepository(ApiClient(), socket);
      final events = <ChatRealtimeEvent>[];
      final sub =
          repo.listenForEvents(userId: 3, token: 't').listen(events.add);

      const message = {
        'id': 7,
        'user_id': 1,
        'username': 'TFN',
        'message': 'Hello everyone',
        'created_at': '2026-11-23T07:31:00Z',
      };
      socket.emit('community-chat.user.3', 'chat.message.sent', message);
      socket.emit('community-chat.user.3', 'chat.message.hidden', {'id': 7});
      socket.emit('community-chat.user.3', 'chat.message.unhidden', message);
      await Future<void>.delayed(Duration.zero);

      expect(events.length, 3);
      expect(events[0], isA<ChatMessageSent>());
      expect((events[0] as ChatMessageSent).message.message, 'Hello everyone');
      expect(events[1], isA<ChatMessageHidden>());
      expect((events[1] as ChatMessageHidden).id, 7);
      expect(events[2], isA<ChatMessageUnhidden>());
      sub.cancel();
    });
  });
}
