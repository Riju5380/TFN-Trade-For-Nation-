import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/storage/haptics_storage.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_haptics.dart';
import 'helpers/fake_live_calls.dart';

/// Automated widget test for the Phase 1 shell navigation skeleton.
///
/// Verifies tab switching across Home, Community Chat, Market, Courses, and
/// News tabs, per-tab top bar icon configuration (Live Calls shortcut +
/// Wallet only on Market, Notification everywhere else, Profile everywhere),
/// and navigation to the Live Calls, Wallet, and Profile screens.
void main() {
  testWidgets('Shell navigation tab switching and top bar routing test',
      (WidgetTester tester) async {
    // Build TfnApp inside ProviderScope, already logged in so it lands on
    // the shell (Home) instead of the /login gate.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Verify initial tab is Home Screen, with Notification (not Wallet) in the top bar.
    // Greeting varies with time of day, so match any of the 4 possible
    // greetings; the name comes from the logged-in fake user (helpers/fake_auth.dart).
    expect(
      find.textContaining(RegExp(
          r'^Good (morning|afternoon|evening|night), Priya Singh 👋🏻$')),
      findsOneWidget,
    );
    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.byTooltip('Wallet'), findsNothing);

    // 2. Tap Chat tab destination (bottom nav label is short "Chat"; the tab
    //    itself is the global Community Chat feed).
    await tester.tap(find.widgetWithText(NavigationDestination, 'Chat'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.byTooltip('Wallet'), findsNothing);

    // 3. Tap Market tab destination — defaults to the Watchlist sub-tab,
    //    and swaps the Notification icon for Wallet in the top bar.
    await tester.tap(find.widgetWithText(NavigationDestination, 'Market'));
    await tester.pumpAndSettle();
    expect(find.text('NIFTY24DECFUT'), findsOneWidget);
    expect(find.byTooltip('Live Calls'), findsOneWidget);
    expect(find.byTooltip('Wallet'), findsOneWidget);
    expect(find.byTooltip('Notifications'), findsNothing);

    // 3b. Tap the Live Calls shortcut — Market-only, immediately left of
    //     Wallet — and confirm it opens the real Live Calls screen.
    await tester.tap(find.byTooltip('Live Calls'));
    await tester.pumpAndSettle();
    expect(find.text('Live Calls'), findsOneWidget); // AppBar title
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 4. Tap Courses tab destination — now the real Explore/Purchased sub-tabs.
    await tester.tap(find.widgetWithText(NavigationDestination, 'Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Explore Courses'), findsOneWidget);

    // 5. Tap News tab destination — the feed itself is now real, fetched
    //    data (no dummy headline to assert on), so check the screen's
    //    static search bar instead, same way Market's checks lean on a
    //    static element rather than fetched data where one exists.
    await tester.tap(find.widgetWithText(NavigationDestination, 'News'));
    await tester.pumpAndSettle();
    expect(
      find.text('Search loaded articles by title or content...'),
      findsOneWidget,
    );

    // 6. Wallet is Market-only now — switch back to Market before reaching it.
    await tester.tap(find.widgetWithText(NavigationDestination, 'Market'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Wallet'));
    await tester.pumpAndSettle();
    expect(find.text('Wallet Screen'), findsOneWidget);

    // Go back from Wallet screen to shell via AppBar back button
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 7. Profile is present on every tab, including Market.
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Priya Singh'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);
  });

  /// Records every `HapticFeedback.vibrate` call made through
  /// `SystemChannels.platform` while [body] runs, without letting the real
  /// platform channel (absent in the test harness) throw.
  Future<List<String?>> recordHapticCalls(
    WidgetTester tester,
    Future<void> Function() body,
  ) async {
    final calls = <String?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          calls.add(call.arguments as String?);
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await body();
    return calls;
  }

  testWidgets(
      'Tab switches play a light haptic on the default System setting',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
          ...hapticsOverrides(), // defaults to System — nothing saved yet
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    final calls = await recordHapticCalls(tester, () async {
      await tester.tap(find.widgetWithText(NavigationDestination, 'Market'));
      await tester.pumpAndSettle();
    });

    expect(calls, contains('HapticFeedbackType.selectionClick'));
  });

  testWidgets('Tab switches also play a light haptic on the explicit On setting',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
          ...hapticsOverrides(
              storage: FakeHapticsStorage()..mode = HapticsMode.on),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    final calls = await recordHapticCalls(tester, () async {
      await tester.tap(find.widgetWithText(NavigationDestination, 'Market'));
      await tester.pumpAndSettle();
    });

    expect(calls, contains('HapticFeedbackType.selectionClick'));
  });

  testWidgets('Tab switches play no haptic once the setting is turned off',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
          ...hapticsOverrides(
              storage: FakeHapticsStorage()..mode = HapticsMode.off),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    final calls = await recordHapticCalls(tester, () async {
      await tester.tap(find.widgetWithText(NavigationDestination, 'Market'));
      await tester.pumpAndSettle();
    });

    expect(calls, isEmpty);
  });
}
