import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/courses/providers/document_study_provider.dart';
import 'helpers/fake_study_storage.dart';

void main() {
  group('DocumentBookmarksNotifier', () {
    test('toggle adds a page, keeps pages sorted, and removes on repeat',
        () async {
      final notifier = DocumentBookmarksNotifier(FakeStudyStorage(), 5);

      await notifier.toggle(7);
      await notifier.toggle(2);
      await notifier.toggle(4);
      expect(notifier.state, [2, 4, 7]);
      expect(notifier.isBookmarked(4), isTrue);

      await notifier.toggle(4);
      expect(notifier.state, [2, 7]);
      expect(notifier.isBookmarked(4), isFalse);
    });

    test('bookmarks are saved and reloaded for the same document only',
        () async {
      final storage = FakeStudyStorage();
      await DocumentBookmarksNotifier(storage, 5).toggle(3);

      final same = DocumentBookmarksNotifier(storage, 5);
      await Future<void>.delayed(Duration.zero);
      expect(same.state, [3]);

      final other = DocumentBookmarksNotifier(storage, 6);
      await Future<void>.delayed(Duration.zero);
      expect(other.state, isEmpty);
    });

    test('corrupt saved data starts with no bookmarks instead of crashing',
        () async {
      final storage = FakeStudyStorage()
        ..data[documentBookmarksKey(9)] = '{not a list';
      final notifier = DocumentBookmarksNotifier(storage, 9);
      await Future<void>.delayed(Duration.zero);
      expect(notifier.state, isEmpty);
    });
  });

  group('last page', () {
    test('round-trips, and is null when nothing was saved', () async {
      final storage = FakeStudyStorage();
      expect(await readLastPage(storage, 1), isNull);

      await writeLastPage(storage, 1, 12);
      expect(await readLastPage(storage, 1), 12);
      expect(await readLastPage(storage, 2), isNull);
    });

    test('page 0 is a real, remembered page', () async {
      final storage = FakeStudyStorage();
      await writeLastPage(storage, 1, 0);
      expect(await readLastPage(storage, 1), 0);
    });

    test('garbage or negative values are ignored', () async {
      final storage = FakeStudyStorage()
        ..data[documentPageKey(1)] = 'abc'
        ..data[documentPageKey(2)] = '-3';
      expect(await readLastPage(storage, 1), isNull);
      expect(await readLastPage(storage, 2), isNull);
    });
  });

  group('night mode', () {
    test('defaults to off, and remembers the choice', () async {
      final storage = FakeStudyStorage();
      expect(await readNightMode(storage), isFalse);

      await writeNightMode(storage, true);
      expect(await readNightMode(storage), isTrue);

      await writeNightMode(storage, false);
      expect(await readNightMode(storage), isFalse);
    });
  });
}
