import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/storage/study_storage.dart';
import 'package:tfn/features/courses/providers/document_study_provider.dart';
import 'package:tfn/features/courses/widgets/document_search_bar.dart';
import 'helpers/fake_study_storage.dart';

/// Pumps a [DocumentSearchBar] with the given state and returns how many times
/// previous / next were tapped.
Future<({List<int> prev, List<int> next})> _pumpBar(
  WidgetTester tester, {
  String query = 'prices',
  bool isSearching = false,
  double? progress,
  int matchCount = 0,
  int? currentMatch,
  int? matchPage,
}) async {
  final prev = <int>[];
  final next = <int>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: DocumentSearchBar(
        query: query,
        isSearching: isSearching,
        progress: progress,
        matchCount: matchCount,
        currentMatch: currentMatch,
        matchPage: matchPage,
        onPrevious: () => prev.add(1),
        onNext: () => next.add(1),
      ),
    ),
  ));
  return (prev: prev, next: next);
}

void main() {
  group('ScopedStudyStorage', () {
    test('two users with the same lesson id never see each other\'s data',
        () async {
      final base = FakeStudyStorage();
      final alice = ScopedStudyStorage(base, 'u1');
      final bob = ScopedStudyStorage(base, 'u2');

      // Both users bookmark "the same" document id 5.
      await DocumentBookmarksNotifier(alice, 5).toggle(6);
      final bobSees = DocumentBookmarksNotifier(bob, 5);
      await Future<void>.delayed(Duration.zero);
      expect(bobSees.state, isEmpty);

      final aliceSees = DocumentBookmarksNotifier(alice, 5);
      await Future<void>.delayed(Duration.zero);
      expect(aliceSees.state, [6]);
    });

    test('writes land under a user-prefixed key', () async {
      final base = FakeStudyStorage();
      await ScopedStudyStorage(base, 'u7').write('k', 'v');

      expect(base.data.keys, ['u7:k']);
      expect(await ScopedStudyStorage(base, 'u7').read('k'), 'v');
      expect(await ScopedStudyStorage(base, 'u8').read('k'), isNull);
    });
  });

  group('DocumentSearchBar', () {
    testWidgets('before typing, it invites a search', (tester) async {
      await _pumpBar(tester, query: '');
      expect(find.text('Type to search the document'), findsOneWidget);
    });

    testWidgets('shows search progress while searching with no match yet',
        (tester) async {
      await _pumpBar(tester, isSearching: true, progress: 0.4);
      expect(find.text('Searching… 40%'), findsOneWidget);
    });

    testWidgets('says when nothing matches, and disables stepping',
        (tester) async {
      final taps = await _pumpBar(tester, query: 'zzz');
      expect(find.text('No matches for "zzz"'), findsOneWidget);

      await tester.tap(find.byTooltip('Next match'));
      await tester.tap(find.byTooltip('Previous match'));
      expect(taps.next, isEmpty);
      expect(taps.prev, isEmpty);
    });

    testWidgets('shows which match and page, and steps through them',
        (tester) async {
      final taps = await _pumpBar(
        tester,
        matchCount: 4,
        currentMatch: 3,
        matchPage: 2,
      );
      expect(find.text('Match 3 of 4 · page 2'), findsOneWidget);

      await tester.tap(find.byTooltip('Next match'));
      await tester.tap(find.byTooltip('Previous match'));
      expect(taps.next, hasLength(1));
      expect(taps.prev, hasLength(1));
    });

    testWidgets('a "+" shows while more matches may still be found',
        (tester) async {
      await _pumpBar(
        tester,
        isSearching: true,
        matchCount: 2,
        currentMatch: 1,
        matchPage: 1,
      );
      expect(find.text('Match 1 of 2+ · page 1'), findsOneWidget);
    });
  });
}
