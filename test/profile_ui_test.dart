import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/storage/haptics_storage.dart';
import 'package:tfn/core/widgets/app_pill_switch.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/profile/screens/profile_screen.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_haptics.dart';

/// Automated widget test for the Profile screen's Haptic Feedback selector.
///
/// Pumped standalone (not the real `TfnApp`), same pattern as
/// `certifications_ui_test.dart` — the session is restored explicitly
/// against a `ProviderContainer` before the widget tree is built.
void main() {
  Future<Widget> buildTestApp(FakeHapticsStorage storage) async {
    final container = ProviderContainer(overrides: [
      ...loggedInAuthOverrides(),
      ...hapticsOverrides(storage: storage),
    ]);
    await container.read(authProvider.notifier).restoreSession();
    return UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: ProfileScreen()),
    );
  }

  /// The single selected segment's value, out of the 3-way System/On/Off
  /// `AppPillSwitch<HapticsMode>`.
  HapticsMode selectedMode(WidgetTester tester) {
    final button = tester.widget<AppPillSwitch<HapticsMode>>(
        find.byType(AppPillSwitch<HapticsMode>));
    return button.selected;
  }

  testWidgets(
      'Haptic Feedback defaults to System when nothing has been saved yet',
      (tester) async {
    await tester.pumpWidget(await buildTestApp(FakeHapticsStorage()));
    await tester.pumpAndSettle();

    expect(selectedMode(tester), HapticsMode.system);
  });

  testWidgets('Picking Off persists the choice', (tester) async {
    final storage = FakeHapticsStorage();
    await tester.pumpWidget(await buildTestApp(storage));
    await tester.pumpAndSettle();

    // The Profile page is longer now, so scroll the button into view first.
    await tester.ensureVisible(find.text('Off'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Off'));
    await tester.pumpAndSettle();

    expect(selectedMode(tester), HapticsMode.off);
    expect(storage.mode, HapticsMode.off);
  });

  testWidgets('A previously-saved "On" choice loads correctly', (tester) async {
    final storage = FakeHapticsStorage()..mode = HapticsMode.on;
    await tester.pumpWidget(await buildTestApp(storage));
    await tester.pumpAndSettle();

    expect(selectedMode(tester), HapticsMode.on);
  });

  testWidgets('the pill labels stay on one line (no "Syste / m" wrapping)',
      (tester) async {
    await tester.pumpWidget(await buildTestApp(FakeHapticsStorage()));
    await tester.pumpAndSettle();

    for (final system in find.text('System').evaluate()) {
      final size = tester.getSize(find.byElementPredicate((e) => e == system));
      // One line of label text is well under 24px tall.
      expect(size.height, lessThan(24));
    }
  });
}
