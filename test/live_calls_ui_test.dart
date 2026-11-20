import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/home/widgets/home_tile.dart';
import 'package:tfn/features/live_calls/models/live_call_model.dart';
import 'package:tfn/features/live_calls/widgets/live_call_card.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_courses.dart';
import 'helpers/fake_live_calls.dart';

/// Automated widget test for the Live Calls screen (REQUIREMENTS.md §5a).
///
/// Pumps the full [TfnApp] (not just [LiveCallsScreen] in isolation) and
/// navigates via Home's "Live Calls" quick action, same as `home_ui_test.dart`
/// — [LiveCallsNotifier] reads `authProvider` for the session token/user id,
/// which only becomes populated once the splash screen's `restoreSession()`
/// has actually run.
void main() {
  Future<void> pumpLiveCalls(
    WidgetTester tester,
    FakeLiveCallsRepository repository,
  ) async {
    // Tall virtual screen so every Home section is built without scrolling.
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...coursesOverrides(),
          ...liveCallsOverrides(repository: repository),
          ...communityChatOverrides(),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();
    final quickAction = find.widgetWithText(HomeTile, 'Live calls');
    await tester.ensureVisible(quickAction);
    await tester.pumpAndSettle();
    await tester.tap(quickAction);
    await tester.pumpAndSettle();
  }

  testWidgets('Live Calls screen shows the backlog, newest calls first',
      (WidgetTester tester) async {
    await pumpLiveCalls(tester, FakeLiveCallsRepository());

    expect(find.byType(LiveCallCard), findsNWidgets(2));
    expect(
        find.widgetWithText(LiveCallCard, 'ADANIPOWER · NSE'), findsOneWidget);
    expect(find.text('BUY'), findsOneWidget);
    expect(find.text('SELL'), findsOneWidget);
  });

  testWidgets(
      'Live Calls screen shows an empty state when the backlog is empty',
      (WidgetTester tester) async {
    await pumpLiveCalls(tester, FakeLiveCallsRepository()..calls = []);

    expect(find.byType(LiveCallCard), findsNothing);
    expect(find.textContaining('No live calls right now'), findsOneWidget);
  });

  testWidgets(
      'Live Calls screen shows an error + retry when the backlog fetch fails',
      (WidgetTester tester) async {
    await pumpLiveCalls(
      tester,
      FakeLiveCallsRepository()
        ..fetchBacklogError = const ApiException(
            statusCode: 500, message: 'Something went wrong.'),
    );

    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Retry'), findsOneWidget);
  });

  testWidgets('A realtime event prepends a new call to the feed',
      (WidgetTester tester) async {
    final repository = FakeLiveCallsRepository();
    await pumpLiveCalls(tester, repository);
    expect(find.byType(LiveCallCard), findsNWidgets(2));

    repository.emitCall(LiveCall(
      id: 3,
      symbol: 'TCS',
      segment: LiveCallSegment.equity,
      timeFrame: LiveCallTimeFrame.positional,
      action: LiveCallAction.buy,
      entryPrice: 4000.0,
      audience: LiveCallAudience.all,
      validityType: LiveCallValidityType.today,
      status: LiveCallStatus.active,
      publishedAt: DateTime(2026, 8, 17, 9, 0),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(LiveCallCard), findsNWidgets(3));
    expect(find.widgetWithText(LiveCallCard, 'TCS'), findsOneWidget);
  });

  testWidgets(
      'Polls the backlog every 60s while the socket is disconnected, and '
      'stops once it reconnects', (WidgetTester tester) async {
    final repository = FakeLiveCallsRepository();
    await pumpLiveCalls(tester, repository);
    expect(find.byType(LiveCallCard), findsNWidgets(2));

    // Socket drops — add a new call to the "server" and let the poll pick
    // it up on its next tick. Using `pump(duration)` rather than
    // `pumpAndSettle()` since a live Timer.periodic never lets the tree
    // settle.
    repository.setConnected(false);
    repository.calls = [
      ...testLiveCalls,
      LiveCall(
        id: 4,
        symbol: 'INFY',
        segment: LiveCallSegment.equity,
        timeFrame: LiveCallTimeFrame.swing,
        action: LiveCallAction.buy,
        entryPrice: 1500.0,
        audience: LiveCallAudience.all,
        validityType: LiveCallValidityType.today,
        status: LiveCallStatus.active,
        publishedAt: DateTime(2026, 8, 18, 9, 0),
      )
    ];
    await tester.pump(const Duration(seconds: 60));
    await tester.pump();
    expect(find.byType(LiveCallCard), findsNWidgets(3));
    expect(find.widgetWithText(LiveCallCard, 'INFY'), findsOneWidget);

    // Reconnect — polling stops, so a further "server-side" change is not
    // picked up without another 60s tick (which we don't advance to here).
    repository.setConnected(true);
    await tester.pump();
    repository.calls = testLiveCalls;
    await tester.pump(const Duration(seconds: 60));
    await tester.pump();
    expect(find.byType(LiveCallCard), findsNWidgets(3));
  });
}
