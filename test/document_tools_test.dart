import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/courses/widgets/document/document_pages_panel.dart';
import 'package:tfn/features/courses/widgets/document/document_sheets.dart';
import 'package:tfn/features/documents/doc_marks_storage.dart';
import 'package:tfn/features/documents/models/doc_highlight.dart';
import 'package:tfn/features/documents/providers/doc_marks_provider.dart';
import 'helpers/fake_doc_marks.dart';

/// Tests for the document viewer's own tools: highlight geometry, the saved
/// format, the bookmarks/highlights state, and the panels. The PDF engine
/// itself needs native code and is not run here.
void main() {
  group('mergeRectsIntoLines', () {
    // PDF coordinates: origin bottom-left, top > bottom.
    HighlightRect ch(double l, double r, double top, double bottom) =>
        HighlightRect(l, top, r, bottom);

    test('joins the letters of one line into a single rectangle', () {
      final merged = mergeRectsIntoLines([
        ch(10, 18, 700, 688),
        ch(18, 26, 700.5, 688.2),
        ch(26, 34, 699.8, 687.9),
      ]);
      expect(merged, hasLength(1));
      expect(merged.single.left, 10);
      expect(merged.single.right, 34);
      expect(merged.single.top, 700.5);
      expect(merged.single.bottom, 687.9);
    });

    test('keeps separate lines apart', () {
      final merged = mergeRectsIntoLines([
        ch(10, 40, 700, 688),
        ch(10, 30, 680, 668), // the next line down
      ]);
      expect(merged, hasLength(2));
    });

    test('ignores empty or invalid rectangles', () {
      expect(
        mergeRectsIntoLines([ch(10, 10, 700, 700), ch(30, 20, 700, 688)]),
        isEmpty,
      );
      expect(mergeRectsIntoLines([]), isEmpty);
    });
  });

  group('highlight storage format', () {
    test('a highlight round-trips through JSON', () {
      final h = testHighlight(color: HighlightColor.pink);
      final copy = DocHighlight.fromJson(h.toJson())!;
      expect(copy.id, h.id);
      expect(copy.page, 2);
      expect(copy.color, HighlightColor.pink);
      expect(copy.rects.single.left, 10);
      expect(copy.text, h.text);
    });

    test('malformed entries are rejected, unknown colours fall back', () {
      expect(DocHighlight.fromJson({'id': 'x'}), isNull);
      expect(DocHighlight.fromJson('nope'), isNull);
      final json = testHighlight().toJson()..['color'] = 'purple';
      expect(DocHighlight.fromJson(json)!.color, HighlightColor.yellow);
    });

    test('DocMarks encode/decode keeps bookmarks and highlights', () {
      final marks = DocMarks(
        bookmarks: {
          46: [4, 2]
        },
        highlights: [testHighlight()],
      );
      final copy = DocMarks.decode(marks.encode());
      expect(copy.bookmarks[46], [4, 2]);
      expect(copy.highlights.single.id, 'h1');
      expect(DocMarks.decode('garbage').highlights, isEmpty);
      expect(DocMarks.decode(null).bookmarks, isEmpty);
    });
  });

  group('DocMarksNotifier', () {
    test('loads saved marks, toggles bookmarks, adds/deletes highlights',
        () async {
      final storage = FakeDocMarksStorage(DocMarks(
        bookmarks: {
          46: [3]
        },
        highlights: [testHighlight(id: 'old')],
      ));
      final container =
          ProviderContainer(overrides: docMarksOverrides(storage: storage));
      addTearDown(container.dispose);

      container.read(docMarksProvider); // start loading
      await Future<void>.delayed(Duration.zero);
      var state = container.read(docMarksProvider);
      expect(state.bookmarksFor(46), [3]);
      expect(state.highlightsFor(46).map((h) => h.id), ['old']);

      final notifier = container.read(docMarksProvider.notifier);
      expect(notifier.toggleBookmark(46, 1), isTrue); // added
      expect(notifier.toggleBookmark(46, 3), isFalse); // removed
      expect(container.read(docMarksProvider).bookmarksFor(46), [1]);
      expect(storage.marks.bookmarks[46], [1]);

      notifier.addHighlight(testHighlight(id: 'new', page: 1));
      state = container.read(docMarksProvider);
      // Ordered by page: the page-1 highlight comes before the page-2 one.
      expect(state.highlightsFor(46).map((h) => h.id), ['new', 'old']);

      notifier.deleteHighlight('old');
      expect(container.read(docMarksProvider).highlightsFor(46).length, 1);
      expect(storage.marks.highlights.single.id, 'new');

      // Removing the last bookmark clears that lesson's entry.
      notifier.toggleBookmark(46, 1);
      expect(storage.marks.bookmarks.containsKey(46), isFalse);
    });
  });

  group('DocumentPagesPanel', () {
    Widget host({
      int currentPage = 2,
      List<int> bookmarks = const [3],
      int highlights = 4,
      bool marksEnabled = true,
      ValueChanged<int>? onGoToPage,
      VoidCallback? onShowHighlights,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: DocumentPagesPanel(
              pageCount: 5,
              currentPage: currentPage,
              bookmarkedPages: bookmarks,
              highlightCount: highlights,
              marksEnabled: marksEnabled,
              onGoToPage: onGoToPage ?? (_) {},
              onShowHighlights: onShowHighlights ?? () {},
              thumbnailBuilder: (page) => Text('thumb $page'),
            ),
          ),
        ),
      );
    }

    testWidgets('lists numbered thumbnails and the two chips', (tester) async {
      await tester.pumpWidget(host());
      expect(find.text('All pages'), findsOneWidget);
      expect(find.text('Bookmarked (1)'), findsOneWidget);
      expect(find.text('Highlights (4)'), findsOneWidget);
      expect(find.text('thumb 1'), findsOneWidget);
      expect(find.text('thumb 2'), findsOneWidget);
    });

    testWidgets('tapping a thumbnail goes to that page', (tester) async {
      int? went;
      await tester.pumpWidget(host(onGoToPage: (p) => went = p));
      await tester.tap(find.text('thumb 2'));
      expect(went, 2);
    });

    testWidgets('the Bookmarked chip narrows the strip to bookmarked pages',
        (tester) async {
      await tester.pumpWidget(host(bookmarks: const [3]));
      await tester.tap(find.text('Bookmarked (1)'));
      await tester.pumpAndSettle();
      expect(find.text('thumb 3'), findsOneWidget);
      expect(find.text('thumb 1'), findsNothing);
    });

    testWidgets('the Bookmarked filter says so when there are no bookmarks',
        (tester) async {
      await tester.pumpWidget(host(bookmarks: const []));
      await tester.tap(find.text('Bookmarked (0)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No bookmarked pages yet'), findsOneWidget);
    });

    testWidgets('the Highlights chip asks to show the list', (tester) async {
      var opened = false;
      await tester.pumpWidget(host(onShowHighlights: () => opened = true));
      await tester.tap(find.text('Highlights (4)'));
      expect(opened, isTrue);
    });

    testWidgets('chips are hidden when marks are not available',
        (tester) async {
      await tester.pumpWidget(host(marksEnabled: false));
      expect(find.textContaining('Bookmarked'), findsNothing);
      expect(find.textContaining('Highlights'), findsNothing);
      expect(find.text('thumb 1'), findsOneWidget);
    });
  });

  group('sheets', () {
    testWidgets('highlight colour sheet returns the chosen colour',
        (tester) async {
      HighlightColor? chosen;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  chosen = await showHighlightColorSheet(context),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Highlight colour'), findsOneWidget);
      await tester.tap(find.text('Green'));
      await tester.pumpAndSettle();
      expect(chosen, HighlightColor.green);
    });

    testWidgets('note sheet returns the trimmed note, nothing when empty',
        (tester) async {
      String? note = 'unset';
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  note = await showDocumentNoteSheet(context, 'The quote'),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('The quote'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  remember this  ');
      await tester.tap(find.text('Save note'));
      await tester.pumpAndSettle();
      expect(note, 'remember this');

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save note'));
      await tester.pumpAndSettle();
      expect(note, isNull);
    });

    testWidgets('highlights sheet lists, jumps and deletes', (tester) async {
      int? went;
      await tester.pumpWidget(ProviderScope(
        overrides: docMarksOverrides(
          storage: FakeDocMarksStorage(DocMarks(highlights: [
            testHighlight(id: 'a', page: 3, text: 'first passage'),
          ])),
        ),
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showHighlightsSheet(
                  context,
                  contentId: 46,
                  onGoToPage: (p) => went = p,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Highlights'), findsOneWidget);
      expect(find.text('Page 3'), findsOneWidget);
      expect(find.text('first passage'), findsOneWidget);

      await tester.tap(find.text('first passage'));
      await tester.pumpAndSettle();
      expect(went, 3);

      // Reopen and delete it.
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete highlight'));
      await tester.pumpAndSettle();
      expect(find.textContaining('No highlights yet'), findsOneWidget);
    });
  });
}
