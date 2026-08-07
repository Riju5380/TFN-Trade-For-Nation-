import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/live_calls/providers/live_calls_provider.dart';
import 'package:tfn/features/live_calls/screens/live_calls_screen.dart';
import 'package:tfn/features/live_calls/widgets/call_category_card.dart';

/// Automated widget test for the Live Calls screen (REQUIREMENTS.md §5a).
void main() {
  testWidgets('Live Calls screen shows locked state by default, then category cards once access is toggled on',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LiveCallsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Defaults to the locked/upsell state (no course purchase / wallet top-up yet).
    expect(find.text('Live Calls Locked'), findsOneWidget);
    expect(find.byType(CallCategoryCard), findsNothing);

    // 2. Toggling the Phase 1 demo-access switch reveals the category cards.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.text('Live Calls Locked'), findsNothing);
    expect(find.widgetWithText(CallCategoryCard, 'Intraday'), findsOneWidget);

    // Scroll to the last card to confirm all 7 dummy categories rendered.
    await tester.scrollUntilVisible(find.text('Options'), 200, scrollable: find.byType(Scrollable));
    expect(find.text('Options'), findsOneWidget);
  });

  test('liveCallCategoriesProvider exposes 7 dummy categories', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final categories = container.read(liveCallCategoriesProvider);
    expect(categories.length, 7);
    expect(categories.map((c) => c.name), contains('Intraday'));
  });
}
