import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/storage/study_storage.dart';
import 'package:tfn/features/courses/models/study_activity_model.dart';
import 'package:tfn/features/courses/providers/study_activity_provider.dart';
import 'package:tfn/features/home/providers/weekly_goal_provider.dart';
import 'package:tfn/features/home/screens/home_screen.dart';
import 'package:tfn/features/home/widgets/home_quick_actions.dart';
import 'package:tfn/features/home/widgets/continue_learning_card.dart';
import 'package:tfn/features/home/widgets/home_courses_for_you.dart';
import 'package:tfn/features/home/widgets/week_streak_card.dart';
import 'package:tfn/features/live_calls/models/live_call_model.dart';
import 'package:tfn/features/live_calls/widgets/live_call_card.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_courses.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_news.dart';
import 'helpers/fake_study_storage.dart';

/// Pumps the real app (logged in) so it lands on Home.
Future<void> _pumpHome(
  WidgetTester tester, {
  FakeStudyStorage? storage,
  FakeLiveCallsRepository? liveCalls,
}) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...loggedInAuthOverrides(),
        ...coursesOverrides(),
        ...liveCallsOverrides(repository: liveCalls),
        ...communityChatOverrides(),
        ...newsOverrides(repository: FakeNewsRepository()),
        studyStorageProvider.overrideWithValue(storage ?? FakeStudyStorage()),
      ],
      child: const TfnApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// A storage pre-filled with [secondsByDay] (day offsets from today: 0 =
/// today, 1 = yesterday...).
FakeStudyStorage _storageWithStudy(Map<int, int> secondsByDayAgo) {
  final now = DateTime.now();
  final storage = FakeStudyStorage();
  storage.data[studyActivityKey] = jsonEncode(StudyActivity(
    secondsByDay: {
      for (final e in secondsByDayAgo.entries)
        StudyActivity.dayKey(DateTime(now.year, now.month, now.day - e.key)):
            e.value,
    },
  ).toJson());
  return storage;
}

void main() {
  group('Home helpers', () {
    test('the greeting follows the hour of the day', () {
      expect(HomeScreen.greetingForHour(8), 'Good morning');
      expect(HomeScreen.greetingForHour(14), 'Good afternoon');
      expect(HomeScreen.greetingForHour(19), 'Good evening');
      expect(HomeScreen.greetingForHour(23), 'Good night');
    });

    test('the week starts on Monday', () {
      // 4 Nov 2026 is a Wednesday.
      expect(startOfWeek(DateTime(2026, 11, 4, 15)), DateTime(2026, 11, 2));
      // A Monday stays itself; a Sunday belongs to the week before.
      expect(startOfWeek(DateTime(2026, 11, 2, 9)), DateTime(2026, 11, 2));
      expect(startOfWeek(DateTime(2026, 11, 8, 23)), DateTime(2026, 11, 2));
    });

    test('time left today counts down to midnight', () {
      expect(timeLeftToday(DateTime(2026, 11, 4, 17, 48)), '6h 12m');
      expect(timeLeftToday(DateTime(2026, 11, 4, 23, 15)), '45 min');
      expect(timeLeftToday(DateTime(2026, 11, 4, 23, 59, 59)), '1 min');
    });

    test('minutes are written as 35 min, 3h or 2h 25m', () {
      expect(formatMinutes(35), '35 min');
      expect(formatMinutes(180), '3h');
      expect(formatMinutes(145), '2h 25m');
    });
  });

  group('Home screen', () {
    testWidgets('greets by first name and shows the four quick actions',
        (tester) async {
      await _pumpHome(tester);

      expect(find.text('Priya'), findsOneWidget);
      expect(find.text('Priya Singh'), findsNothing);
      for (final label in [
        'Live calls',
        'Community',
        'My notes',
        'Certificates',
      ]) {
        expect(find.widgetWithText(HomeActionCard, label), findsOneWidget,
            reason: label);
      }
      expect(find.text('Latest news'), findsOneWidget);
    });

    testWidgets('each quick action has its own colour', (tester) async {
      await _pumpHome(tester);

      final accents = tester
          .widgetList<HomeActionCard>(find.byType(HomeActionCard))
          .map((card) => card.tone.accent)
          .toSet();
      expect(accents.length, 4);
    });

    testWidgets('quick actions open their pages', (tester) async {
      await _pumpHome(tester);

      await tester.tap(find.widgetWithText(HomeActionCard, 'Live calls'));
      await tester.pumpAndSettle();
      expect(find.byType(LiveCallCard), findsWidgets);
    });

    testWidgets('a realtime live call shows NEW until the feed is opened',
        (tester) async {
      final repository = FakeLiveCallsRepository();
      await _pumpHome(tester, liveCalls: repository);

      expect(find.text('NEW'), findsNothing);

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
      expect(find.text('NEW'), findsOneWidget);

      await tester.tap(find.widgetWithText(HomeActionCard, 'Live calls'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('NEW'), findsNothing);
    });
  });

  group('Courses for you', () {
    testWidgets('lists courses the student can still buy, with price',
        (tester) async {
      await _pumpHome(tester);

      expect(find.text('Courses for you'), findsOneWidget);
      expect(find.byType(HomeCourseCard), findsWidgets);
      // The fake catalogue's unpurchased course.
      expect(
        find.descendant(
            of: find.byType(HomeCourseCard),
            matching: find.text('Options Trading Masterclass')),
        findsOneWidget,
      );
    });

    testWidgets('tapping a course opens its page', (tester) async {
      await _pumpHome(tester);

      await tester.tap(find.byType(HomeCourseCard).first);
      await tester.pumpAndSettle();
      expect(find.text('Buy Course'), findsOneWidget);
    });

    testWidgets('comes before the streak card and the quick actions',
        (tester) async {
      await _pumpHome(tester);

      final courses = tester.getTopLeft(find.text('Courses for you')).dy;
      final streak = tester.getTopLeft(find.byType(WeekStreakCard)).dy;
      final actions = tester.getTopLeft(find.byType(HomeQuickActions)).dy;
      expect(courses, lessThan(streak));
      expect(streak, lessThan(actions));
    });
  });

  group('Streak and weekly goal card', () {
    testWidgets('with no study yet it invites the student to begin',
        (tester) async {
      await _pumpHome(tester);

      expect(find.text('Start your streak'), findsOneWidget);
      expect(find.text('Study for 1 minute to begin'), findsOneWidget);
    });

    testWidgets('studied yesterday but not today: the streak is at risk',
        (tester) async {
      await _pumpHome(tester, storage: _storageWithStudy({1: 600}));

      expect(find.text('1 day streak'), findsOneWidget);
      expect(find.textContaining('left today'), findsOneWidget);
    });

    testWidgets('studied today: no countdown, a "Studied today" chip',
        (tester) async {
      await _pumpHome(tester, storage: _storageWithStudy({0: 600}));

      expect(find.text('1 day streak'), findsOneWidget);
      expect(find.text('Studied today'), findsOneWidget);
      expect(find.textContaining('left today'), findsNothing);
    });

    testWidgets('reaching the weekly goal says so', (tester) async {
      // 4 hours today is above the default 3 hour goal.
      await _pumpHome(tester, storage: _storageWithStudy({0: 4 * 3600}));

      expect(find.text('Weekly goal reached'), findsOneWidget);
    });

    testWidgets('shows the chosen weekly goal and lets the student change it',
        (tester) async {
      // 10 minutes studied this week, so the card shows time still to go.
      final storage = _storageWithStudy({0: 600});
      await _pumpHome(tester, storage: storage);
      expect(find.text('Goal 3h'), findsOneWidget);
      expect(find.text('10 min this week'), findsOneWidget);
      expect(find.text('2h 50m left this week'), findsOneWidget);

      await tester.tap(find.text('Goal 3h'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1h'));
      await tester.pumpAndSettle();

      expect(find.text('Goal 1h'), findsOneWidget);
      expect(find.text('50 min left this week'), findsOneWidget);
      expect(storage.data[weeklyGoalKey], '60');

      // The longest choice is 10 hours.
      await tester.tap(find.text('Goal 1h'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10h'));
      await tester.pumpAndSettle();
      expect(find.text('Goal 10h'), findsOneWidget);
      expect(storage.data[weeklyGoalKey], '600');
    });

    testWidgets('the weekly goal can be as long as 10 hours', (tester) async {
      final storage = FakeStudyStorage();
      await _pumpHome(tester, storage: storage);

      await tester.tap(find.text('Goal 3h'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('10h'));
      await tester.pumpAndSettle();

      expect(find.text('Goal 10h'), findsOneWidget);
      expect(storage.data[weeklyGoalKey], '600');
    });

    testWidgets('tapping the flame explains how the streak works',
        (tester) async {
      await _pumpHome(tester, storage: _storageWithStudy({1: 600}));

      await tester.tap(find.byTooltip('How your streak works'));
      await tester.pumpAndSettle();

      expect(find.text('How your streak works'), findsOneWidget);
      expect(find.text('Your streak is 1 day in a row.'), findsOneWidget);
      expect(find.text('What counts as a study day'), findsOneWidget);
      expect(find.textContaining('at least 1 minute'), findsOneWidget);
      expect(find.textContaining('document'), findsOneWidget);
      expect(find.text('When it resets'), findsOneWidget);
    });

    testWidgets('the streak pill by the greeting opens the same explanation',
        (tester) async {
      await _pumpHome(tester);

      await tester.tap(find.byTooltip('About your streak'));
      await tester.pumpAndSettle();

      expect(find.text('How your streak works'), findsOneWidget);
      expect(find.text('You have no streak yet. Study today to start one.'),
          findsOneWidget);
    });
  });

  group('Continue learning card', () {
    testWidgets('a student with a purchased course is offered to continue',
        (tester) async {
      await _pumpHome(tester);
      expect(find.byType(ContinueLearningCard), findsOneWidget);
      expect(find.text('CONTINUE LEARNING'), findsOneWidget);
    });
  });
}
