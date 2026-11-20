import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';

/// Tests the Terms & Conditions page reached from the Login screen's
/// "I agree to the Terms & Conditions" link.
void main() {
  testWidgets(
      'Tapping the Terms link opens the Terms page, and "I Agree" ticks the box',
      (WidgetTester tester) async {
    // A tall virtual screen so nothing on the login form is off-screen.
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedOutAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Login has two checkboxes: Remember me (0) and Terms (1). Terms starts
    // unticked.
    Checkbox termsBox() => tester.widget<Checkbox>(find.byType(Checkbox).at(1));
    expect(termsBox().value, isFalse);

    // The link text opens the Terms page with its version chip and sections.
    await tester.tap(find.text('Terms & Conditions'));
    await tester.pumpAndSettle();
    expect(find.text('Version v1.3 · 15 Jul 2026'), findsOneWidget);
    expect(find.text('1. About TFN'), findsOneWidget);
    expect(
        find.text('2. Education only, not investment advice'), findsOneWidget);

    // "I Agree" closes the page and ticks the box on the login form.
    await tester.tap(find.text('I Agree'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(termsBox().value, isTrue);
  });
}
