import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';

/// Automated widget test for the Phase 1 shell navigation skeleton.
///
/// Verifies tab switching across Home, Forex, Market, Courses, and News tabs,
/// as well as top-level navigation to Wallet and Profile screens.
void main() {
  testWidgets('Shell navigation tab switching and top bar routing test',
      (WidgetTester tester) async {
    // Build TfnApp inside ProviderScope
    await tester.pumpWidget(
      const ProviderScope(
        child: TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Verify initial tab is Home Screen
    expect(find.text('Quick Actions'), findsOneWidget);

    // 2. Tap Forex tab destination
    await tester.tap(find.text('Forex'));
    await tester.pumpAndSettle();
    expect(find.text('USD/INR'), findsOneWidget);

    // 3. Tap Market tab destination
    await tester.tap(find.text('Market'));
    await tester.pumpAndSettle();
    expect(find.text('Market Screen'), findsOneWidget);

    // 4. Tap Courses tab destination
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Courses Screen'), findsOneWidget);

    // 5. Tap News tab destination
    await tester.tap(find.text('News'));
    await tester.pumpAndSettle();
    expect(
      find.text('RBI Keeps Repo Rate Unchanged at 6.5%: What It Means for Traders'),
      findsOneWidget,
    );

    // 6. Tap Wallet persistent icon in top bar
    await tester.tap(find.byTooltip('Wallet'));
    await tester.pumpAndSettle();
    expect(find.text('Wallet Screen'), findsOneWidget);

    // Go back from Wallet screen to shell via AppBar back button
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 7. Tap Profile persistent icon in top bar
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile Screen'), findsOneWidget);
  });
}
