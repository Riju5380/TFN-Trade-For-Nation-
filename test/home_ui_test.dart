import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/features/home/widgets/quick_action_block.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_courses.dart';

/// Automated widget test for the Home screen quick-action launcher grid.
void main() {
  testWidgets(
      'Home screen renders 7 quick action blocks and handles navigation correctly',
      (WidgetTester tester) async {
    // Build TfnApp inside ProviderScope, already logged in so it lands on
    // the shell (Home) instead of the /login gate.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...coursesOverrides(),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Verify Home Screen greeting (time-of-day varies, so match any of the
    //    4 possible greetings, and the name comes from the logged-in fake
    //    user — see helpers/fake_auth.dart) and 7 quick-action blocks exist.
    expect(
      find.textContaining(RegExp(
          r'^Good (morning|afternoon|evening|night), Priya Singh 👋🏻$')),
      findsOneWidget,
    );
    expect(find.widgetWithText(QuickActionBlock, 'Virtual Trading'),
        findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'Courses'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'Live Calls'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'News'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'IPOs'), findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'Community Chat'),
        findsOneWidget);
    expect(find.widgetWithText(QuickActionBlock, 'Certifications'),
        findsOneWidget);

    // Helper closure to ensure a block is visible and tap it
    Future<void> tapQuickAction(String title) async {
      final finder = find.widgetWithText(QuickActionBlock, title);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    // 2. Tap Virtual Trading -> switches tab to Market tab, defaulting to
    //    the Watchlist sub-tab (seeded with a few default symbols).
    await tapQuickAction('Virtual Trading');
    expect(find.text('NIFTY24DECFUT'), findsOneWidget);

    // Switch back to Home tab
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();

    // 3. Tap Courses -> switches tab to Courses tab (now the real Explore/
    //    Purchased sub-tabs, defaulting to Explore Courses).
    await tapQuickAction('Courses');
    expect(find.text('Explore Courses'), findsOneWidget);

    // Switch back to Home tab
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();

    // 4. Tap News -> switches tab to News tab — the feed itself is now
    //    real, fetched data (no dummy headline to assert on), so check the
    //    screen's static search bar instead.
    await tapQuickAction('News');
    expect(
      find.text('Search loaded articles by title or content...'),
      findsOneWidget,
    );

    // Switch back to Home tab
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();

    // 5. Tap Live Calls -> navigates to the real LiveCallsScreen (now fully
    //    scoped), defaulting to the locked/upsell state (no access yet).
    await tapQuickAction('Live Calls');
    expect(find.text('Live Calls'), findsOneWidget); // AppBar title
    expect(find.text('Live Calls Locked'), findsOneWidget);

    // Go back to Home
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 6. Tap IPOs -> switches to the Market tab and jumps straight to its
    //    IPOs sub-tab (not a pushed route — same tab-switch pattern as
    //    Virtual Trading, via marketTabRequestProvider).
    await tapQuickAction('IPOs');
    expect(find.text('Northgate Renewables Ltd.'), findsOneWidget);

    // Switch back to Home tab
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();

    // 7. Tap Community Chat -> switches to the Chat tab (global feed, now
    //    fully built), not a pushed route. Defaults to the locked state.
    await tapQuickAction('Community Chat');
    expect(find.text('Community Chat is a course perk'), findsOneWidget);

    // Switch back to Home tab
    await tester.tap(find.widgetWithText(NavigationDestination, 'Home'));
    await tester.pumpAndSettle();

    // 8. Tap Certifications -> navigates to the real CertificationsScreen
    //    (now fully scoped), showing the empty state since no certificates
    //    are approved by default.
    await tapQuickAction('Certifications');
    expect(find.text('Certifications'), findsOneWidget); // AppBar title
    expect(find.text('No certificates yet'), findsOneWidget);
  });
}
