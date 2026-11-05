import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/courses/models/lesson_note_model.dart';
import 'package:tfn/features/courses/providers/lesson_study_provider.dart';
import 'helpers/fake_study_storage.dart';

void main() {
  group('formatClock', () {
    test('shows m:ss under an hour and h:mm:ss from an hour', () {
      expect(formatClock(Duration.zero), '0:00');
      expect(formatClock(const Duration(seconds: 9)), '0:09');
      expect(formatClock(const Duration(minutes: 6, seconds: 32)), '6:32');
      expect(formatClock(const Duration(hours: 1, minutes: 2, seconds: 3)),
          '1:02:03');
    });

    test('never shows a negative time', () {
      expect(formatClock(const Duration(seconds: -5)), '0:00');
    });
  });

  group('LessonNotesNotifier', () {
    test('adds notes sorted by video position and ignores blank text',
        () async {
      final storage = FakeStudyStorage();
      final notifier = LessonNotesNotifier(storage, 7);

      await notifier.add(const Duration(minutes: 15), 'Theta decay speeds up');
      await notifier.add(
          const Duration(minutes: 6), '  Delta is a probability ');
      await notifier.add(const Duration(minutes: 9), '   ');

      expect(notifier.state.map((n) => n.text),
          ['Delta is a probability', 'Theta decay speeds up']);
      expect(notifier.state.first.timeLabel, '6:00');
    });

    test('notes are saved and reloaded for the same lesson only', () async {
      final storage = FakeStudyStorage();
      final first = LessonNotesNotifier(storage, 7);
      await first.add(const Duration(seconds: 30), 'Remember this');

      // A new notifier for the same lesson sees the saved note.
      final reloaded = LessonNotesNotifier(storage, 7);
      await Future<void>.delayed(Duration.zero);
      expect(reloaded.state.single.text, 'Remember this');

      // A different lesson does not.
      final other = LessonNotesNotifier(storage, 8);
      await Future<void>.delayed(Duration.zero);
      expect(other.state, isEmpty);
    });

    test('remove deletes just that note', () async {
      final notifier = LessonNotesNotifier(FakeStudyStorage(), 1);
      await notifier.add(const Duration(seconds: 10), 'one');
      await notifier.add(const Duration(seconds: 20), 'two');

      await notifier.remove(notifier.state.first.id);

      expect(notifier.state.single.text, 'two');
    });

    test('corrupt saved data starts with no notes instead of crashing',
        () async {
      final storage = FakeStudyStorage()..data[lessonNotesKey(3)] = 'not json';
      final notifier = LessonNotesNotifier(storage, 3);
      await Future<void>.delayed(Duration.zero);
      expect(notifier.state, isEmpty);
    });
  });

  group('resume point', () {
    test('round-trips, and ignores positions under 5 seconds', () async {
      final storage = FakeStudyStorage();
      expect(await readResumePoint(storage, 5), isNull);

      await writeResumePoint(storage, 5, const Duration(minutes: 21));
      expect(await readResumePoint(storage, 5), const Duration(minutes: 21));

      await writeResumePoint(storage, 5, const Duration(seconds: 3));
      expect(await readResumePoint(storage, 5), isNull);
    });

    test('writing null clears it (lesson finished)', () async {
      final storage = FakeStudyStorage();
      await writeResumePoint(storage, 5, const Duration(minutes: 10));
      await writeResumePoint(storage, 5, null);
      expect(await readResumePoint(storage, 5), isNull);
    });
  });
}
