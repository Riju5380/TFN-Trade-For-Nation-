import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/features/news/screens/news_screen.dart';
import 'helpers/fake_auth.dart';

/// Automated widget test for Phase 1 News tab UI with search and dynamic category filtering.
void main() {
  testWidgets(
      'News feed list, search bar, dynamic category chips, composed filtering, and detail view test',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: loggedInAuthOverrides(),
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Navigate to the News tab (tab index 4)
    await tester.tap(find.widgetWithText(NavigationDestination, 'News'));
    await tester.pumpAndSettle();

    // 2. Verify search field and dynamic category chips exist in viewport
    expect(find.byType(TextField), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'All'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Forex'), findsOneWidget);

    // 3. Verify NewsCards are rendered initially
    expect(find.byType(NewsCard), findsWidgets);
    final headline1Finder = find.text(
      'RBI Keeps Repo Rate Unchanged at 6.5%: What It Means for Traders',
    );
    expect(headline1Finder, findsOneWidget);

    // 4. Test category chip filtering (select "Forex")
    final forexChipFinder = find.widgetWithText(FilterChip, 'Forex');
    await tester.tap(forexChipFinder);
    await tester.pumpAndSettle();

    // Forex news headline should be visible; RBI headline should NOT be visible
    expect(
      find.text(
          'USD/INR Forex Outlook: Rupee Holds Firm Ahead of US Fed Rate Decision'),
      findsOneWidget,
    );
    expect(headline1Finder, findsNothing);

    // 5. Test composed search filtering on top of category selection
    // Enter search text "Rupee" into search bar
    await tester.enterText(find.byType(TextField), 'Rupee');
    await tester.pumpAndSettle();

    expect(
      find.text(
          'USD/INR Forex Outlook: Rupee Holds Firm Ahead of US Fed Rate Decision'),
      findsOneWidget,
    );

    // Enter non-matching search text "Gold" while Forex chip is selected
    await tester.enterText(find.byType(TextField), 'Gold');
    await tester.pumpAndSettle();
    expect(find.text('No news items match your search or filter.'),
        findsOneWidget);

    // 6. Reset search via clear button
    final clearButtonFinder = find.byIcon(Icons.clear);
    expect(clearButtonFinder, findsOneWidget);
    await tester.tap(clearButtonFinder);
    await tester.pumpAndSettle();

    // Forex news should reappear
    expect(
      find.text(
          'USD/INR Forex Outlook: Rupee Holds Firm Ahead of US Fed Rate Decision'),
      findsOneWidget,
    );

    // 7. Reset category filter by tapping "All" chip
    await tester.tap(find.widgetWithText(FilterChip, 'All'));
    await tester.pumpAndSettle();

    // Full feed restored
    expect(headline1Finder, findsOneWidget);

    // 8. Scroll to first news card and tap to navigate to NewsDetailScreen
    await tester.scrollUntilVisible(
      headline1Finder,
      100.0,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(headline1Finder);
    await tester.pumpAndSettle();

    // Verify News Detail screen contents and category badge
    expect(find.text('News Detail'), findsOneWidget);
    expect(headline1Finder, findsWidgets);
    expect(find.text('RBI Policy'), findsWidgets);
    expect(
      find.text('Video Player (Phase 4 integration)'),
      findsOneWidget,
    );

    // 9. Navigate back to News feed
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Verify back on News feed screen
    expect(find.text('News Detail'), findsNothing);
    expect(headline1Finder, findsOneWidget);
  });
}
