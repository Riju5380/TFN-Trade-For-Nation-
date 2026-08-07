import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/community_chat/screens/chat_feed_screen.dart';
import 'package:tfn/features/community_chat/widgets/message_bubble.dart';

/// Automated widget test for the Community Chat global feed (REQUIREMENTS.md §3).
void main() {
  testWidgets(
      'Chat feed shows locked state by default, then blocked and active states via the demo selector, '
      'and lets a user post a message', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: ChatFeedScreen())),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Defaults to the locked (no course purchase) state.
    expect(find.text('Community Chat is a course perk'), findsOneWidget);
    expect(find.byType(MessageBubble), findsNothing);

    // 2. Switch demo access to Blocked.
    await tester.tap(find.text('Blocked'));
    await tester.pumpAndSettle();
    expect(find.text("You've been blocked"), findsOneWidget);

    // 3. Switch demo access to Active — seeded mock messages + input bar appear.
    await tester.tap(find.text('Active'));
    await tester.pumpAndSettle();
    expect(find.text("You've been blocked"), findsNothing);
    expect(find.byType(MessageBubble), findsWidgets);
    expect(find.text('Ananya R.'), findsOneWidget);

    // 4. Post a new message via the input bar.
    await tester.enterText(find.byType(TextField), 'Hello everyone!');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(find.text('Hello everyone!'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
  });
}
