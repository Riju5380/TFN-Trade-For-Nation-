import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/live_calls/providers/live_calls_provider.dart';
import 'package:tfn/features/live_calls/screens/live_calls_screen.dart';
import 'package:tfn/features/live_calls/widgets/admin_message_card.dart';

/// Automated widget test for the Live Calls screen (REQUIREMENTS.md §5a).
void main() {
  testWidgets(
      'Live Calls screen shows locked state by default, then message cards once access is toggled on',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LiveCallsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Defaults to the locked/upsell state (no course purchase / wallet top-up yet).
    expect(find.text('Live Calls Locked'), findsOneWidget);
    expect(find.byType(AdminMessageCard), findsNothing);

    // 2. Toggling the Phase 1 demo-access switch reveals the message cards.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.text('Live Calls Locked'), findsNothing);
    expect(
        find.widgetWithText(AdminMessageCard, 'Market Update'), findsOneWidget);

    // Scroll to the last card to confirm all 4 dummy messages rendered.
    await tester.scrollUntilVisible(find.text('Options Strategy Note'), 200,
        scrollable: find.byType(Scrollable));
    expect(find.text('Options Strategy Note'), findsOneWidget);
  });

  test('liveCallMessagesProvider exposes the dummy messages, newest first', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final messages = container.read(liveCallMessagesProvider);
    expect(messages.length, 4);
    expect(messages.map((m) => m.header), contains('Market Update'));

    for (var i = 0; i < messages.length - 1; i++) {
      expect(
          messages[i].publishedAt.isAfter(messages[i + 1].publishedAt), isTrue);
    }
  });
}
