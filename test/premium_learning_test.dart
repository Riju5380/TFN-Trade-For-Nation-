import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/storage/study_storage.dart';
import 'package:tfn/features/courses/models/course_model.dart';
import 'package:tfn/features/courses/models/lesson_ref_model.dart';
import 'package:tfn/features/courses/models/study_activity_model.dart';
import 'package:tfn/features/courses/providers/lesson_study_provider.dart';
import 'package:tfn/features/courses/providers/my_notes_provider.dart';
import 'package:tfn/features/courses/providers/study_activity_provider.dart';
import 'package:tfn/features/courses/screens/my_notes_screen.dart';
import 'helpers/fake_study_storage.dart';

Course _course({int? validityDays, DateTime? accessExpiresAt}) => Course(
      id: 1,
      title: 'Advanced Trading',
      slug: 'advanced-trading',
      description: '',
      price: 100,
      isFree: false,
      instructorName: 'TFN',
      ratingCount: 0,
      studentCount: 0,
      hasAccess: true,
      createdAt: DateTime(2026, 1, 1),
      validityDays: validityDays,
      accessExpiresAt: accessExpiresAt,
    );

void main() {
  group('formatStudyTime', () {
    test('minutes under an hour, then hours and minutes', () {
      expect(formatStudyTime(0), '0 min');
      expect(formatStudyTime(59), '0 min');
      expect(formatStudyTime(25 * 60), '25 min');
      expect(formatStudyTime(60 * 60), '1h');
      expect(formatStudyTime(80 * 60), '1h 20m');
    });
  });

  group('StudyActivity', () {
    final today = DateTime(2026, 11, 4);

    StudyActivity days(Map<String, int> d) => StudyActivity(secondsByDay: d);

    test('weekSeconds adds the last 7 days only', () {
      final activity = days({
        '2026-11-04': 600, // today
        '2026-10-29': 300, // 6 days ago: counted
        '2026-10-28': 9999, // 7 days ago: not counted
      });
      expect(activity.weekSeconds(today), 900);
    });

    test('streak counts consecutive days back from today', () {
      final activity = days({
        '2026-11-04': 120,
        '2026-11-03': 120,
        '2026-11-02': 120,
        '2026-10-31': 120, // gap on 11-01 ends the streak
      });
      expect(activity.streak(today), 3);
    });

    test('streak is not broken just because today has no study yet', () {
      final activity = days({'2026-11-03': 120, '2026-11-02': 120});
      expect(activity.streak(today), 2);
    });

    test('a day under a minute does not count toward the streak', () {
      final activity = days({'2026-11-04': 30});
      expect(activity.streak(today), 0);
    });

    test('round-trips through JSON, including the last lesson', () {
      const activity = StudyActivity(
        secondsByDay: {'2026-11-04': 90},
        lastLesson: LastLesson(
          courseId: 2,
          moduleId: 3,
          contentId: 4,
          courseTitle: 'Course',
          lessonTitle: 'Lesson',
        ),
      );
      final copy = StudyActivity.fromJson(
          jsonDecode(jsonEncode(activity.toJson())) as Map<String, dynamic>);
      expect(copy.secondsByDay, {'2026-11-04': 90});
      expect(copy.lastLesson?.lessonTitle, 'Lesson');
      expect(copy.lastLesson?.contentId, 4);
    });
  });

  group('StudyActivityNotifier', () {
    test('adds time per day and saves it when flushed', () async {
      final storage = FakeStudyStorage();
      final notifier = StudyActivityNotifier(storage);

      notifier.addSeconds(5, now: DateTime(2026, 11, 4, 9));
      notifier.addSeconds(5, now: DateTime(2026, 11, 4, 18));
      notifier.addSeconds(5, now: DateTime(2026, 11, 5, 9));
      expect(notifier.state.secondsByDay, {'2026-11-04': 10, '2026-11-05': 5});

      // Small amounts are batched, so nothing is written yet...
      expect(storage.data.containsKey(studyActivityKey), isFalse);
      // ...until flushed.
      await notifier.flush();
      expect(storage.data.containsKey(studyActivityKey), isTrue);

      final reloaded = StudyActivityNotifier(storage);
      await Future<void>.delayed(Duration.zero);
      expect(reloaded.state.secondsByDay['2026-11-04'], 10);
    });

    test('ignores zero or negative seconds', () {
      final notifier = StudyActivityNotifier(FakeStudyStorage());
      notifier.addSeconds(0);
      notifier.addSeconds(-5);
      expect(notifier.state.secondsByDay, isEmpty);
    });
  });

  group('Course.access', () {
    final now = DateTime(2026, 11, 4, 12);

    test('no validity_days means lifetime access', () {
      final info = _course().access(now: now);
      expect(info.kind, CourseAccessKind.lifetime);
      expect(info.label, 'Lifetime access');
    });

    test('validity_days without an expiry date only states the window', () {
      final info = _course(validityDays: 30).access(now: now);
      expect(info.kind, CourseAccessKind.limited);
      expect(info.label, '30-day access');
      expect(info.daysLeft, isNull); // never a made-up countdown
    });

    test('a known expiry gives a countdown, rounded up', () {
      final info = _course(
        validityDays: 30,
        accessExpiresAt: now.add(const Duration(days: 12, hours: 3)),
      ).access(now: now);
      expect(info.kind, CourseAccessKind.limited);
      expect(info.label, '13 days left');
      expect(info.daysLeft, 13);
    });

    test('within a week is "expiring soon"; hours left still reads 1 day', () {
      final soon = _course(
        accessExpiresAt: now.add(const Duration(days: 3)),
      ).access(now: now);
      expect(soon.kind, CourseAccessKind.expiringSoon);

      final hours = _course(
        accessExpiresAt: now.add(const Duration(hours: 2)),
      ).access(now: now);
      expect(hours.label, '1 day left');
    });

    test('a passed expiry is "Access expired"', () {
      final info = _course(
        accessExpiresAt: now.subtract(const Duration(days: 1)),
      ).access(now: now);
      expect(info.kind, CourseAccessKind.expired);
      expect(info.label, 'Access expired');
    });

    test('fromJson reads the optional access_expires_at field', () {
      Map<String, dynamic> json(Object? expires) => {
            'id': 1,
            'title': 't',
            'slug': 's',
            'price': 10,
            'is_free': false,
            'rating_count': 0,
            'student_count': 0,
            'has_access': true,
            'created_at': '2026-01-01T00:00:00Z',
            'access_expires_at': expires,
          };

      expect(Course.fromJson(json(null)).accessExpiresAt, isNull);
      expect(Course.fromJson(json('not a date')).accessExpiresAt, isNull);
      expect(Course.fromJson(json('2026-12-01T00:00:00Z')).accessExpiresAt,
          DateTime.utc(2026, 12, 1));
    });
  });

  group('notes hub data', () {
    test('groups notes by lesson, sorted by course then lesson', () async {
      final storage = FakeStudyStorage();
      await rememberLessonRef(
        storage,
        const LessonRef(
            contentId: 2,
            courseId: 20,
            moduleId: 1,
            courseTitle: 'B Course',
            lessonTitle: 'Lesson 2'),
      );
      await rememberLessonRef(
        storage,
        const LessonRef(
            contentId: 1,
            courseId: 10,
            moduleId: 1,
            courseTitle: 'A Course',
            lessonTitle: 'Lesson 1'),
      );
      await LessonNotesNotifier(storage, 1)
          .add(const Duration(seconds: 30), 'first');
      await LessonNotesNotifier(storage, 2)
          .add(const Duration(seconds: 5), 'second');

      final groups = await loadAllNotes(storage);

      expect(groups.map((g) => g.lesson.courseTitle), ['A Course', 'B Course']);
      expect(groups.first.notes.single.text, 'first');
    });

    test('a lesson whose notes were all deleted is left out', () async {
      final storage = FakeStudyStorage();
      await rememberLessonRef(
        storage,
        const LessonRef(
            contentId: 1,
            courseId: 10,
            moduleId: 1,
            courseTitle: 'A',
            lessonTitle: 'L'),
      );
      final notifier = LessonNotesNotifier(storage, 1);
      await notifier.add(const Duration(seconds: 1), 'gone soon');
      await notifier.remove(notifier.state.single.id);

      expect(await loadAllNotes(storage), isEmpty);
    });
  });

  group('MyNotesScreen', () {
    /// Storage holding two lessons' notes in two courses.
    Future<FakeStudyStorage> seeded() async {
      final storage = FakeStudyStorage();
      await rememberLessonRef(
        storage,
        const LessonRef(
            contentId: 1,
            courseId: 10,
            moduleId: 1,
            courseTitle: 'Options Mastery',
            lessonTitle: 'Reading delta'),
      );
      await rememberLessonRef(
        storage,
        const LessonRef(
            contentId: 2,
            courseId: 11,
            moduleId: 1,
            courseTitle: 'Chart Patterns',
            lessonTitle: 'Breakouts'),
      );
      await LessonNotesNotifier(storage, 1).add(
          const Duration(minutes: 6, seconds: 32), 'Delta is a probability');
      await LessonNotesNotifier(storage, 2)
          .add(const Duration(seconds: 45), 'Wait for the retest');
      return storage;
    }

    Widget host(StudyStorage storage) => ProviderScope(
          overrides: [studyStorageProvider.overrideWithValue(storage)],
          child: const MaterialApp(home: MyNotesScreen()),
        );

    testWidgets('shows notes grouped by course, with their times',
        (tester) async {
      await tester.pumpWidget(host(await seeded()));
      await tester.pumpAndSettle();

      expect(find.text('CHART PATTERNS'), findsOneWidget);
      expect(find.text('OPTIONS MASTERY'), findsOneWidget);
      expect(find.text('Reading delta'), findsOneWidget);
      expect(find.text('Delta is a probability'), findsOneWidget);
      expect(find.text('6:32'), findsOneWidget);
    });

    testWidgets('search filters notes and says when nothing matches',
        (tester) async {
      await tester.pumpWidget(host(await seeded()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'retest');
      await tester.pumpAndSettle();
      expect(find.text('Wait for the retest'), findsOneWidget);
      expect(find.text('Delta is a probability'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No notes match "zzz".'), findsOneWidget);
    });

    testWidgets('deleting a note removes it from the list', (tester) async {
      await tester.pumpWidget(host(await seeded()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete note').first);
      await tester.pumpAndSettle();

      // One of the two notes is gone (the other remains).
      final remaining = [
        find.text('Delta is a probability').evaluate().length,
        find.text('Wait for the retest').evaluate().length,
      ];
      expect(remaining.reduce((a, b) => a + b), 1);
    });

    testWidgets('shows an empty state with no notes', (tester) async {
      await tester.pumpWidget(host(FakeStudyStorage()));
      await tester.pumpAndSettle();

      expect(find.textContaining('No notes yet'), findsOneWidget);
    });
  });
}
