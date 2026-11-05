import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/courses/widgets/document_page_strip.dart';

/// Pumps a strip for a 62-page document inside a normal app, with the given
/// state, returning the pages the tests tapped.
Future<List<int>> _pump(
  WidgetTester tester, {
  int current = 0,
  List<int> bookmarks = const [],
  bool bookmarksOnly = false,
  VoidCallback? onToggle,
}) async {
  final selected = <int>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: DocumentPageStrip(
          total: 62,
          current: current,
          bookmarks: bookmarks,
          bookmarksOnly: bookmarksOnly,
          onToggleBookmarksOnly: onToggle ?? () {},
          onSelect: selected.add,
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return selected;
}

void main() {
  testWidgets('shows the page tiles and jumps when one is tapped',
      (tester) async {
    final selected = await _pump(tester);

    expect(find.text('All pages'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    await tester.tap(find.text('3'));
    // Tiles are 0-based underneath: the tile labelled 3 is page index 2.
    expect(selected, [2]);
  });

  testWidgets('the tile for the current page is marked as selected',
      (tester) async {
    // Semantics must be on BEFORE the widget is built.
    final handle = tester.ensureSemantics();
    await _pump(tester, current: 1);

    // Page 2 (index 1) is selected; page 3 is not.
    expect(
        tester
            .getSemantics(find.bySemanticsLabel('Page 2'))
            .flagsCollection
            .isSelected
            .name,
        'isTrue');
    expect(
        tester
            .getSemantics(find.bySemanticsLabel('Page 3'))
            .flagsCollection
            .isSelected
            .name,
        isNot('isTrue'));
    handle.dispose();
  });

  testWidgets('a long document scrolls to bring the current page into view',
      (tester) async {
    // Page 50 would be far off-screen without auto-scrolling.
    await _pump(tester, current: 49);

    expect(find.text('50'), findsOneWidget);
    expect(find.text('1'), findsNothing);
  });

  testWidgets('bookmarked pages carry a bookmark icon', (tester) async {
    await _pump(tester, bookmarks: [0, 2]);

    // Two tiles are bookmarked, and the filter chip shows its own icon too.
    expect(find.byIcon(Icons.bookmark_rounded), findsNWidgets(3));
    expect(find.text('Bookmarked (2)'), findsOneWidget);
  });

  testWidgets('"bookmarks only" lists just the bookmarked pages',
      (tester) async {
    final selected =
        await _pump(tester, bookmarks: [4, 9], bookmarksOnly: true);

    expect(find.text('Bookmarked pages'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('1'), findsNothing);
    expect(find.text('6'), findsNothing);

    await tester.tap(find.text('10'));
    expect(selected, [9]);
  });

  testWidgets('with no bookmarks, "bookmarks only" explains how to add one',
      (tester) async {
    await _pump(tester, bookmarksOnly: true);

    expect(find.textContaining('No bookmarks yet'), findsOneWidget);
  });

  testWidgets('tapping the Bookmarked chip calls the toggle', (tester) async {
    var toggled = 0;
    await _pump(tester, onToggle: () => toggled++);

    await tester.tap(find.text('Bookmarked (0)'));
    expect(toggled, 1);
  });
}
