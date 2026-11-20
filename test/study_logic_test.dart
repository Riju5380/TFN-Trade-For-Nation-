import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/streak/models/study_data.dart';
import 'package:tfn/features/streak/study_logic.dart';

/// Unit tests for the streak and weekly-goal rules and the saved-data format.
void main() {
  // Wednesday 18 Nov 2026, mid-afternoon.
  final now = DateTime(2026, 11, 18, 15, 0);
  String key(int month, int day) => dayKey(DateTime(2026, month, day));

  group('currentStreak', () {
    test('is 0 with no study at all', () {
      expect(currentStreak({}, now), 0);
    });

    test('counts today alone as 1 once it reaches a minute', () {
      expect(currentStreak({key(11, 18): 60}, now), 1);
      expect(currentStreak({key(11, 18): 59}, now), 0);
    });

    test('counts consecutive days back from today', () {
      final days = {key(11, 18): 90, key(11, 17): 600, key(11, 16): 61};
      expect(currentStreak(days, now), 3);
    });

    test('stays alive until midnight when only yesterday was studied', () {
      final days = {key(11, 17): 600, key(11, 16): 600};
      expect(currentStreak(days, now), 2);
    });

    test('resets to 0 after a whole missed day', () {
      // Studied the day before yesterday, nothing yesterday or today.
      expect(currentStreak({key(11, 16): 600}, now), 0);
    });

    test('a gap ends the run', () {
      final days = {key(11, 18): 90, key(11, 16): 600, key(11, 15): 600};
      expect(currentStreak(days, now), 1);
    });

    test('works across a month boundary', () {
      final dec2 = DateTime(2026, 12, 2, 9, 0);
      final days = {
        dayKey(DateTime(2026, 12, 2)): 120,
        dayKey(DateTime(2026, 12, 1)): 120,
        dayKey(DateTime(2026, 11, 30)): 120,
      };
      expect(currentStreak(days, dec2), 3);
    });
  });

  group('weekly total', () {
    test('the week starts on Monday', () {
      expect(startOfWeek(now), DateTime(2026, 11, 16));
      // A Sunday still belongs to the week that began on the previous Monday.
      expect(
          startOfWeek(DateTime(2026, 11, 22, 23, 0)), DateTime(2026, 11, 16));
    });

    test('adds Monday up to today and ignores the previous week', () {
      final days = {
        key(11, 15): 9999, // previous Sunday - not this week
        key(11, 16): 600, // Monday
        key(11, 18): 300, // today
      };
      expect(weeklySeconds(days, now), 900);
    });
  });

  group('formatting', () {
    test('formatMinutes', () {
      expect(formatMinutes(45), '45m');
      expect(formatMinutes(180), '3h');
      expect(formatMinutes(178), '2h 58m');
    });

    test('formatStudiedThisWeek', () {
      expect(formatStudiedThisWeek(0), '0 min this week');
      expect(formatStudiedThisWeek(150), '2 min this week');
      expect(formatStudiedThisWeek(3900), '1h 5m this week');
    });

    test('formatTimeLeft', () {
      expect(formatTimeLeft(180, 120), '2h 58m left this week');
      expect(formatTimeLeft(180, 180 * 60), 'Weekly goal reached');
      expect(formatTimeLeft(60, 5000), 'Weekly goal reached');
    });
  });

  group('StudyData storage format', () {
    test('round-trips through encode and decode', () {
      final data = StudyData(
        secondsByDay: {key(11, 18): 125},
        weeklyGoalMinutes: 300,
        lastLesson: const LastLesson(
            courseId: 4, courseTitle: 'Course', lessonTitle: 'Lesson'),
      );
      final decoded = StudyData.decode(data.encode());
      expect(decoded.secondsByDay, {key(11, 18): 125});
      expect(decoded.weeklyGoalMinutes, 300);
      expect(decoded.lastLesson?.lessonTitle, 'Lesson');
    });

    test('falls back to defaults for missing or corrupted data', () {
      expect(StudyData.decode(null).weeklyGoalMinutes, 180);
      expect(StudyData.decode('').secondsByDay, isEmpty);
      expect(StudyData.decode('not json').weeklyGoalMinutes, 180);
      expect(StudyData.decode('[1,2,3]').secondsByDay, isEmpty);
    });
  });
}
