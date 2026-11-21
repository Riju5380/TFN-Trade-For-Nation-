import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/storage/haptics_storage.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/shell/widgets/top_bar_avatar.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_haptics.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_wallet.dart';

/// Automated widget test for the shell: the floating 5-tab navigation
/// (Home, Chat, Market, Courses, News), the top bar (Support button + profile
/// avatar on every tab), and the haptic tick on tab switches.
void main() {
  test('TopBarAvatar.initialsOf builds up to two upper-case initials', () {
    expect(TopBarAvatar.initialsOf('Archisman Saha'), 'AS');
    expect(TopBarAvatar.initialsOf('  priya   kumari  singh '), 'PS');
    expect(TopBarAvatar.initialsOf('madonna'), 'M');
    expect(TopBarAvatar.initialsOf(''), '?');
    expect(TopBarAvatar.initialsOf(null), '?');
  });

  testWidgets('Shell shows 5 tabs and the same top bar on each',
      (WidgetTester tester) async {
    // Build TfnApp inside ProviderScope, already logged in so it lands on
    // the shell (Home) instead of the /login gate.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
            ...paperWalletOverrides(),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // The floating bar has exactly the 5 tabs - Market (Paper Trading) is
    // back in the centre slot.
    expect(find.byType(TfnNavItem), findsNWidgets(5));
    for (final label in ['Home', 'Chat', 'Market', 'Courses', 'News']) {
      expect(find.widgetWithText(TfnNavItem, label), findsOneWidget);
    }

    // Top bar: Support button + profile avatar (initials of the fake user
    // "Priya Singh"); the old Notification / Wallet / Live Calls icons are gone.
    void expectTopBar() {
      expect(find.byTooltip('Support'), findsOneWidget);
      expect(find.byTooltip('Profile'), findsOneWidget);
      expect(find.text('PS'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsNothing);
      expect(find.byTooltip('Wallet'), findsNothing);
    }

    expectTopBar();

    // Switching through every tab keeps the same top bar.
    for (final label in ['Chat', 'Market', 'Courses', 'News', 'Home']) {
      await tester.tap(find.widgetWithText(TfnNavItem, label));
      await tester.pumpAndSettle();
      expectTopBar();
    }

    // Courses tab still shows its real content.
    await tester.tap(find.widgetWithText(TfnNavItem, 'Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Explore'), findsOneWidget);

    // The avatar opens Profile.
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Priya Singh'), findsOneWidget);
    // "Log out" sits at the bottom of a long, lazily-built list.
    await tester.scrollUntilVisible(find.text('Log out'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Log out'), findsOneWidget);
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

  testWidgets('Tab switches play a light haptic on the default System setting',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
            ...paperWalletOverrides(),
          ...hapticsOverrides(), // defaults to System - nothing saved yet
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    final calls = await recordHapticCalls(tester, () async {
      await tester.tap(find.widgetWithText(TfnNavItem, 'Chat'));
      await tester.pumpAndSettle();
    });

    expect(calls, contains('HapticFeedbackType.selectionClick'));
  });

  testWidgets(
      'Tab switches also play a light haptic on the explicit On setting',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
            ...paperWalletOverrides(),
          ...hapticsOverrides(
              storage: FakeHapticsStorage()..mode = HapticsMode.on),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    final calls = await recordHapticCalls(tester, () async {
      await tester.tap(find.widgetWithText(TfnNavItem, 'Chat'));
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
            ...paperWalletOverrides(),
          ...hapticsOverrides(
              storage: FakeHapticsStorage()..mode = HapticsMode.off),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    final calls = await recordHapticCalls(tester, () async {
      await tester.tap(find.widgetWithText(TfnNavItem, 'Chat'));
      await tester.pumpAndSettle();
    });

    expect(calls, isEmpty);
  });
}
