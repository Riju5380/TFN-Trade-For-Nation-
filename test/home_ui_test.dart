import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/features/home/widgets/quick_action_block.dart';

/// Automated widget test for the Home screen quick-action launcher grid.
void main() {
  testWidgets('Home screen renders 7 quick action blocks and handles navigation correctly',
      (WidgetTester tester) async {
    // Build TfnApp inside ProviderScope
    await tester.pumpWidget(
      const ProviderScope(
        child: TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Verify Home Screen title and 7 quick-action blocks exist
    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'Virtual Trading'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'Courses'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'Live Calls'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'News'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'IPOs'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'Community Chat'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'Certifications'), findsOneWidget);

    // Helper closure to ensure a block is visible and tap it
    Future<void> tapQuickAction(String title) async {
      final finder = find.widgetWithText(QuickActionBlock, title);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    // 2. Tap Virtual Trading -> switches tab to Market tab
    await tapQuickAction('Virtual Trading');
    expect(find.text('Market Screen'), findsOneWidget);

    // Switch back to Home tab
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();

    // 3. Tap Courses -> switches tab to Courses tab
    await tapQuickAction('Courses');
    expect(find.text('Courses Screen'), findsOneWidget);

    // Switch back to Home tab
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();

    // 4. Tap News -> switches tab to News tab
    await tapQuickAction('News');
    expect(
      find.text('RBI Keeps Repo Rate Unchanged at 6.5%: What It Means for Traders'),
      findsOneWidget,
    );

    // Switch back to Home tab
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();

    // 5. Tap Live Calls -> navigates to ComingSoonScreen with title "Live Calls"
    await tapQuickAction('Live Calls');
    expect(find.text('Live Calls'), findsNWidgets(2)); // AppBar + body
    expect(find.textContaining('This feature is coming soon!'), findsOneWidget);

    // Go back to Home
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 6. Tap IPOs -> navigates to ComingSoonScreen with title "IPOs"
    await tapQuickAction('IPOs');
    expect(find.text('IPOs'), findsNWidgets(2));

    // Go back to Home
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 7. Tap Community Chat -> navigates to ComingSoonScreen with title "Community Chat"
    await tapQuickAction('Community Chat');
    expect(find.text('Community Chat'), findsNWidgets(2));

    // Go back to Home
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 8. Tap Certifications -> navigates to ComingSoonScreen with title "Certifications"
    await tapQuickAction('Certifications');
    expect(find.text('Certifications'), findsNWidgets(2));
  });
}
