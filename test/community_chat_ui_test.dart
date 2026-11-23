import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/community_chat/models/chat_message_model.dart';
import 'package:tfn/features/community_chat/providers/community_chat_provider.dart';
import 'package:tfn/features/community_chat/repository/community_chat_repository.dart';
import 'package:tfn/features/community_chat/widgets/report_message_sheet.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_courses.dart';
import 'helpers/fake_live_calls.dart';

/// Automated tests for the Community Chat feature (REQUIREMENTS.md §3,
/// `BACKEND_API_STATUS.md` §10).
///
/// Split into two groups, same reasoning as `news_ui_test.dart`:
/// [CommunityChatNotifier]'s async/timer-driven logic (pagination, realtime
/// event handling, polling) is exercised directly against a
/// [ProviderContainer], while [ChatFeedScreen]'s rendering/interaction is
/// exercised by pumping the full [TfnApp] and navigating to the Chat tab.
void main() {
  Future<ProviderContainer> buildLoggedInContainer(
    FakeCommunityChatRepository repository,
  ) async {
    final container = ProviderContainer(overrides: [
      ...loggedInAuthOverrides(),
      ...communityChatOverrides(repository: repository),
    ]);
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).restoreSession();
    container.read(communityChatProvider); // instantiate, kicks off the load
    // The constructor's async work runs on the microtask queue ahead of
    // this — awaiting a further public async call guarantees it's settled.
    await container.read(communityChatProvider.notifier).refresh();
    return container;
  }

  group('ChatMessage.fromJson', () {
    test('parses a bare message object (the backlog/realtime shape)', () {
      final message = ChatMessage.fromJson({
        'id': 42,
        'user_id': 8,
        'username': 'Pratap21',
        'message': 'Anyone else watching the banking index?',
        'created_at': '2026-08-18T09:06:31+00:00',
      });

      expect(message.id, 42);
      expect(message.userId, 8);
      expect(message.username, 'Pratap21');
    });

    test(
        'parses a data-wrapped message object (the real send-response '
        "shape — Laravel's default JsonResource wrapping)", () {
      final message = ChatMessage.fromJson({
        'data': {
          'id': 42,
          'user_id': 8,
          'username': 'Pratap21',
          'message': 'Anyone else watching the banking index?',
          'created_at': '2026-08-18T09:06:31+00:00',
        },
      });

      expect(message.id, 42);
      expect(message.userId, 8);
      expect(message.username, 'Pratap21');
    });
  });

  group('CommunityChatNotifier', () {
    test('loads the first page and subscribes to realtime on the happy path',
        () async {
      final repository = FakeCommunityChatRepository();
      final container = await buildLoggedInContainer(repository);

      final state = container.read(communityChatProvider);
      expect(state.eligibility, ChatEligibility.eligible);
      expect(state.messages, testChatMessages);

      repository.emitEvent(ChatMessageSent(ChatMessage(
        id: 3,
        userId: 8,
        username: 'Pratap21',
        message: 'It broke through!',
        createdAt: DateTime(2026, 8, 18, 9, 10),
      )));
      await Future<void>.delayed(Duration.zero);

      final updated = container.read(communityChatProvider).messages;
      expect(updated.length, 3);
      expect(updated.first.message, 'It broke through!');
    });

    test(
        'a 403 on the first page marks the user not eligible and never '
        'subscribes to realtime', () async {
      final repository = FakeCommunityChatRepository()
        ..fetchBacklogError = const ChatAccessDeniedException();
      final container = await buildLoggedInContainer(repository);

      final state = container.read(communityChatProvider);
      expect(state.eligibility, ChatEligibility.notEligible);
      expect(state.messages, isEmpty);

      // Emitting is safe even with no listener — confirms nothing crashes
      // and nothing is applied, since the subscription was never made.
      repository.emitEvent(ChatMessageSent(testChatMessages.first));
      await Future<void>.delayed(Duration.zero);
      expect(container.read(communityChatProvider).messages, isEmpty);
    });

    test(
        'loadOlder appends the next page and clears nextCursor once '
        'exhausted', () async {
      final repository = FakeCommunityChatRepository();
      final container = await buildLoggedInContainer(repository);
      expect(container.read(communityChatProvider).nextCursor, 'cursor-1');

      await container.read(communityChatProvider.notifier).loadOlder();

      final state = container.read(communityChatProvider);
      expect(state.messages.length, 3);
      expect(state.messages.last, testOlderChatMessages.first);
      expect(state.nextCursor, isNull);
    });

    test('sendMessage success prepends the echoed message and returns true',
        () async {
      final repository = FakeCommunityChatRepository();
      final container = await buildLoggedInContainer(repository);

      final result = await container
          .read(communityChatProvider.notifier)
          .sendMessage('Hello everyone!');

      expect(result, isTrue);
      final state = container.read(communityChatProvider);
      expect(state.messages.first.message, 'Hello everyone!');
      expect(state.sendError, isNull);
      expect(state.isRestricted, isFalse);
    });

    test(
        'a sent message is shown once when the realtime push arrives BEFORE '
        'the send response', () async {
      // The live server publishes the event while handling the request, so
      // the push usually beats the HTTP response. This used to show every
      // message the user sent twice.
      final repository = FakeCommunityChatRepository()
        ..echoBeforeResponse = true;
      final container = await buildLoggedInContainer(repository);

      final result = await container
          .read(communityChatProvider.notifier)
          .sendMessage('Hello everyone!');

      expect(result, isTrue);
      final copies = container
          .read(communityChatProvider)
          .messages
          .where((m) => m.message == 'Hello everyone!');
      expect(copies.length, 1);
    });

    test(
        'a sent message is shown once when the realtime push arrives AFTER '
        'the send response', () async {
      final repository = FakeCommunityChatRepository();
      final container = await buildLoggedInContainer(repository);

      await container
          .read(communityChatProvider.notifier)
          .sendMessage('Hello everyone!');
      final sent = container.read(communityChatProvider).messages.first;
      repository.emitEvent(ChatMessageSent(sent));
      await Future<void>.delayed(Duration.zero);

      final copies = container
          .read(communityChatProvider)
          .messages
          .where((m) => m.message == 'Hello everyone!');
      expect(copies.length, 1);
    });

    test(
        'sendMessage restricted (muted/banned) sets isRestricted and '
        'returns false', () async {
      final repository = FakeCommunityChatRepository()
        ..sendMessageError = const ChatRestrictedException(
            'You are muted in the chat until 2026-08-21T11:29:51+00:00.');
      final container = await buildLoggedInContainer(repository);

      final result = await container
          .read(communityChatProvider.notifier)
          .sendMessage('test');

      expect(result, isFalse);
      final state = container.read(communityChatProvider);
      expect(state.isRestricted, isTrue);
      expect(state.restrictionMessage,
          'You are muted in the chat until 2026-08-21T11:29:51+00:00.');
    });

    test(
        'sendMessage blocked content sets a transient sendError without '
        'restricting the session', () async {
      final repository = FakeCommunityChatRepository()
        ..sendMessageError = const ChatBlockedContentException(
            'Your message contains restricted content and cannot be sent.');
      final container = await buildLoggedInContainer(repository);

      final result = await container
          .read(communityChatProvider.notifier)
          .sendMessage('badword');

      expect(result, isFalse);
      final state = container.read(communityChatProvider);
      expect(state.sendError,
          'Your message contains restricted content and cannot be sent.');
      expect(state.isRestricted, isFalse);
    });

    test('a hidden event removes the message and an unhidden event restores it',
        () async {
      final repository = FakeCommunityChatRepository();
      final container = await buildLoggedInContainer(repository);
      final target = testChatMessages.first;

      repository.emitEvent(ChatMessageHidden(target.id));
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(communityChatProvider).messages.map((m) => m.id),
        isNot(contains(target.id)),
      );

      repository.emitEvent(ChatMessageUnhidden(target));
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(communityChatProvider).messages.map((m) => m.id),
        contains(target.id),
      );
    });

    test(
        'an unanticipated fetchBacklog exception (not one of the typed '
        'chat exceptions) still resets isLoading rather than leaving the '
        'screen stuck on a spinner', () async {
      final repository = FakeCommunityChatRepository()
        ..fetchBacklogError = const FormatException('unexpected shape');
      final container = await buildLoggedInContainer(repository);

      final state = container.read(communityChatProvider);
      expect(state.isLoading, isFalse);
      expect(state.loadError, isNotNull);
    });

    test(
        'an unanticipated sendMessage exception still resets isSending and '
        'returns false, rather than leaving the input stuck disabled until '
        'the app restarts', () async {
      final repository = FakeCommunityChatRepository()
        ..sendMessageError = const FormatException('unexpected shape');
      final container = await buildLoggedInContainer(repository);

      final result = await container
          .read(communityChatProvider.notifier)
          .sendMessage('hello');

      expect(result, isFalse);
      final state = container.read(communityChatProvider);
      expect(state.isSending, isFalse);
      expect(state.sendError, isNotNull);
    });

    test("reportMessage rethrows the backend's rejection", () async {
      final repository = FakeCommunityChatRepository()
        ..reportMessageError = const ApiException(
            statusCode: 422, message: 'You cannot report your own message.');
      final container = await buildLoggedInContainer(repository);

      await expectLater(
        container
            .read(communityChatProvider.notifier)
            .reportMessage(testChatMessages.first.id, 'spam'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('ChatFeedScreen', () {
    Future<void> pumpChatTab(
      WidgetTester tester,
      FakeCommunityChatRepository repository,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...coursesOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(repository: repository),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Chat'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the backlog', (tester) async {
      await pumpChatTab(tester, FakeCommunityChatRepository());

      expect(
          find.text('Anyone else watching the banking index?'), findsOneWidget);
      expect(find.text('Morning all!'), findsOneWidget);
    });

    testWidgets(
        'shows the access-denied view when not eligible, and its Paper '
        'Trading button navigates to Wallet', (tester) async {
      final repository = FakeCommunityChatRepository()
        ..fetchBacklogError = const ChatAccessDeniedException();
      await pumpChatTab(tester, repository);

      expect(find.text('Community Chat is locked'), findsOneWidget);
      expect(
          find.widgetWithText(FilledButton, 'Explore Courses'), findsOneWidget);

      // The view scrolls (the floating nav bar overlaps its lower edge on
      // the small test screen), so bring the button into view first.
      final paperTrading = find.widgetWithText(OutlinedButton, 'Paper Trading');
      await tester.ensureVisible(paperTrading);
      await tester.pumpAndSettle();
      await tester.tap(paperTrading);
      await tester.pumpAndSettle();
      expect(find.text('Wallet Screen'), findsOneWidget);
    });

    testWidgets('sending a message adds it to the feed', (tester) async {
      await pumpChatTab(tester, FakeCommunityChatRepository());

      await tester.enterText(find.byType(TextField), 'Hello everyone!');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();

      expect(find.text('Hello everyone!'), findsOneWidget);
    });

    testWidgets(
        'a mute/ban rejection disables the input for the rest of the session',
        (tester) async {
      final repository = FakeCommunityChatRepository()
        ..sendMessageError = const ChatRestrictedException(
            'You are muted in the chat until 2026-08-21T11:29:51+00:00.');
      await pumpChatTab(tester, repository);

      await tester.enterText(find.byType(TextField), 'test');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();

      expect(
          find.text(
              'You are muted in the chat until 2026-08-21T11:29:51+00:00.'),
          findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).enabled,
        isFalse,
      );
    });

    testWidgets(
        'a blocked-word rejection shows an error but keeps the typed text '
        'editable', (tester) async {
      final repository = FakeCommunityChatRepository()
        ..sendMessageError = const ChatBlockedContentException(
            'Your message contains restricted content and cannot be sent.');
      await pumpChatTab(tester, repository);

      await tester.enterText(find.byType(TextField), 'badword');
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();

      expect(
          find.text(
              'Your message contains restricted content and cannot be sent.'),
          findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'badword',
      );
    });

    testWidgets('a realtime .sent event prepends a new message',
        (tester) async {
      final repository = FakeCommunityChatRepository();
      await pumpChatTab(tester, repository);

      repository.emitEvent(ChatMessageSent(ChatMessage(
        id: 3,
        userId: 8,
        username: 'Pratap21',
        message: 'It broke through!',
        createdAt: DateTime(2026, 8, 18, 9, 10),
      )));
      await tester.pumpAndSettle();

      expect(find.text('It broke through!'), findsOneWidget);
    });

    testWidgets('a hidden event removes a message; unhidden restores it',
        (tester) async {
      final repository = FakeCommunityChatRepository();
      await pumpChatTab(tester, repository);
      final target = testChatMessages.first;

      repository.emitEvent(ChatMessageHidden(target.id));
      await tester.pumpAndSettle();
      expect(find.text(target.message), findsNothing);

      repository.emitEvent(ChatMessageUnhidden(target));
      await tester.pumpAndSettle();
      expect(find.text(target.message), findsOneWidget);
    });

    testWidgets(
        'long-pressing another user\'s message opens the report sheet and '
        'submits successfully', (tester) async {
      await pumpChatTab(tester, FakeCommunityChatRepository());

      await tester.longPress(find.text('Morning all!'));
      await tester.pumpAndSettle();
      expect(find.text('Report message'), findsOneWidget);

      await tester.enterText(
        find.descendant(
            of: find.byType(ReportMessageSheet),
            matching: find.byType(TextField)),
        'Promotional spam',
      );
      // The sheet scrolls on a small screen, so bring the button into view.
      await tester
          .ensureVisible(find.widgetWithText(FilledButton, 'Submit report'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Submit report'));
      await tester.pumpAndSettle();

      expect(find.text('Report submitted.'), findsOneWidget);
    });

    testWidgets(
        'polls the first page every 60s while disconnected, and stops once '
        'it reconnects', (tester) async {
      final repository = FakeCommunityChatRepository();
      await pumpChatTab(tester, repository);
      expect(
          find.text('Anyone else watching the banking index?'), findsOneWidget);

      // Socket drops — add a new message "server-side" and let the poll
      // pick it up on its next tick. `pump(duration)`, not `pumpAndSettle()`,
      // since a live Timer.periodic never lets the tree settle.
      repository.setConnected(false);
      repository.messages = [
        ChatMessage(
          id: 3,
          userId: 8,
          username: 'Pratap21',
          message: 'Polled update',
          createdAt: DateTime(2026, 8, 18, 9, 20),
        ),
        ...testChatMessages,
      ];
      await tester.pump(const Duration(seconds: 60));
      await tester.pump();
      expect(find.text('Polled update'), findsOneWidget);

      // Reconnect — polling stops, so a further "server-side" change is not
      // picked up without another 60s tick (which we don't advance to here).
      repository.setConnected(true);
      await tester.pump();
      repository.messages = testChatMessages;
      await tester.pump(const Duration(seconds: 60));
      await tester.pump();
      expect(find.text('Polled update'), findsOneWidget);
    });
  });
}
