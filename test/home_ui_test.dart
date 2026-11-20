import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/features/home/widgets/home_tile.dart';
import 'package:tfn/features/live_calls/models/live_call_model.dart';
import 'package:tfn/features/live_calls/widgets/live_call_card.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/streak/models/study_data.dart';
import 'package:tfn/features/streak/study_logic.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_courses.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_news.dart';
import 'helpers/fake_study.dart';

/// A fixed "today" (a Wednesday) used so streak numbers are predictable.
final DateTime _today = DateTime(2026, 11, 18, 15, 0);

/// Pumps the whole app, logged in, on a tall virtual screen so every Home
/// section is built without scrolling.
Future<void> _pumpHome(
  WidgetTester tester, {
  FakeStudyStorage? study,
  FakeLiveCallsRepository? liveCalls,
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...loggedInAuthOverrides(),
        ...coursesOverrides(),
        ...newsOverrides(),
        ...liveCallsOverrides(repository: liveCalls),
        ...communityChatOverrides(),
        ...studyOverrides(storage: study, now: _today),
      ],
      child: const TfnApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Automated widget tests for the redesigned Home screen and its streak card.
void main() {
  testWidgets('Home shows the greeting, courses, streak, tiles and news',
      (WidgetTester tester) async {
    await _pumpHome(tester);

    // Greeting: time-of-day line + the fake user's first name.
    expect(
      find.textContaining(RegExp(r'^Good (morning|afternoon|evening|night)$')),
      findsOneWidget,
    );
    expect(find.text('Priya'), findsOneWidget);

    // Courses for you: the explore (not-yet-owned) fake courses.
    expect(find.text('Courses for you'), findsOneWidget);
    expect(find.text('Options Trading Masterclass'), findsOneWidget);
    // A course the user already owns is not offered again here.
    expect(find.text('Equity Trading Fundamentals'), findsNothing);

    // No study yet: the streak card invites the user to start.
    expect(find.text('Start your streak'), findsOneWidget);
    expect(find.text('Study for 1 minute to begin'), findsOneWidget);
    expect(find.text('Goal 3h'), findsOneWidget);
    // No lesson opened yet, so no Continue learning card.
    expect(find.text('CONTINUE LEARNING'), findsNothing);

    // The four tiles.
    for (final title in [
      'Live calls',
      'Community',
      'My notes',
      'Certificates'
    ]) {
      expect(find.widgetWithText(HomeTile, title), findsOneWidget);
    }

    // Latest news from the fake feed.
    expect(find.text('Latest news'), findsOneWidget);
    expect(find.text('RBI Keeps Repo Rate Unchanged at 6.5%'), findsOneWidget);
  });

  testWidgets('Tiles open Live calls, Community and Certificates',
      (WidgetTester tester) async {
    await _pumpHome(tester);

    // Live calls -> the backend-backed feed (the fake repository's calls).
    await tester.tap(find.widgetWithText(HomeTile, 'Live calls'));
    await tester.pumpAndSettle();
    expect(find.text('Live Calls'), findsOneWidget); // top bar page title
    expect(find.text('ADANIPOWER · NSE'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Community -> switches to the Chat tab (eligible by default).
    await tester.tap(find.widgetWithText(HomeTile, 'Community'));
    await tester.pumpAndSettle();
    expect(
        find.text('Anyone else watching the banking index?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TfnNavItem, 'Home'));
    await tester.pumpAndSettle();

    // Certificates -> the real Certifications screen (empty state).
    await tester.tap(find.widgetWithText(HomeTile, 'Certificates'));
    await tester.pumpAndSettle();
    expect(find.text('Certifications'), findsOneWidget);
    expect(find.text('No certificates yet'), findsOneWidget);
  });

  testWidgets('"See all" on Courses for you opens the Courses tab',
      (WidgetTester tester) async {
    await _pumpHome(tester);

    await tester.tap(find.text('See all').first);
    await tester.pumpAndSettle();
    expect(find.text('Explore Courses'), findsOneWidget);
  });

  testWidgets('Streak card shows saved study time, and the goal can be changed',
      (WidgetTester tester) async {
    // Studied 10 minutes today (and 5 minutes yesterday): a 2-day streak.
    final storage = FakeStudyStorage(StudyData(secondsByDay: {
      dayKey(_today): 600,
      dayKey(DateTime(2026, 11, 17)): 300,
    }));
    await _pumpHome(tester, study: storage);

    expect(find.text('2 day streak'), findsOneWidget);
    expect(find.text('Studied today'), findsOneWidget);
    expect(find.text('15 min this week'), findsOneWidget);
    expect(find.text('2h 45m left this week'), findsOneWidget);

    // Open the goal picker and choose 5h.
    await tester.tap(find.text('Goal 3h'));
    await tester.pumpAndSettle();
    expect(find.text('How long would you like to study each week?'),
        findsOneWidget);
    await tester.tap(find.text('5h'));
    await tester.pumpAndSettle();
    expect(find.text('Goal 5h'), findsOneWidget);
    expect(find.text('4h 45m left this week'), findsOneWidget);
    // The choice was saved to the phone.
    expect(storage.data.weeklyGoalMinutes, 300);
  });

  testWidgets('Tapping the flame explains how the streak works',
      (WidgetTester tester) async {
    final storage =
        FakeStudyStorage(StudyData(secondsByDay: {dayKey(_today): 120}));
    await _pumpHome(tester, study: storage);

    await tester.tap(find.bySemanticsLabel('How your streak works'));
    await tester.pumpAndSettle();

    expect(find.text('Your streak is 1 day in a row.'), findsOneWidget);
    expect(find.text('What counts as a study day'), findsOneWidget);
    expect(find.text('When it resets'), findsOneWidget);
    expect(find.text('Study time and streaks are saved on this phone only.'),
        findsOneWidget);
  });

  testWidgets('A saved last lesson shows the Continue learning card',
      (WidgetTester tester) async {
    final storage = FakeStudyStorage(const StudyData(
      lastLesson: LastLesson(
        courseId: 7,
        courseTitle: 'Equity Trading Fundamentals',
        lessonTitle: 'Welcome video',
      ),
    ));
    await _pumpHome(tester, study: storage);

    expect(find.text('CONTINUE LEARNING'), findsOneWidget);
    expect(find.text('Welcome video'), findsOneWidget);
    expect(find.text('Equity Trading Fundamentals'), findsOneWidget);
  });

  testWidgets(
      'A realtime Live Call shows a badge on the Live calls tile, '
      'cleared once the feed is opened', (WidgetTester tester) async {
    final repository = FakeLiveCallsRepository();
    await _pumpHome(tester, liveCalls: repository);

    Finder liveCallsBadge() => find.descendant(
          of: find.widgetWithText(HomeTile, 'Live calls'),
          matching: find.byType(Badge),
        );

    // 1. No unseen call yet — no badge.
    expect(liveCallsBadge(), findsNothing);

    // 2. A call arrives over the (fake) socket while the user is on Home.
    repository.emitCall(LiveCall(
      id: 99,
      symbol: 'RELIANCE',
      segment: LiveCallSegment.equity,
      timeFrame: LiveCallTimeFrame.intraday,
      action: LiveCallAction.buy,
      entryPrice: 2500.0,
      audience: LiveCallAudience.all,
      validityType: LiveCallValidityType.today,
      status: LiveCallStatus.active,
      publishedAt: DateTime(2026, 8, 17, 10, 0),
    ));
    await tester.pumpAndSettle();
    expect(liveCallsBadge(), findsOneWidget);

    // 3. Opening the feed marks it seen — the badge disappears.
    await tester.tap(find.widgetWithText(HomeTile, 'Live calls'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(LiveCallCard, 'RELIANCE'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(liveCallsBadge(), findsNothing);
  });
}
