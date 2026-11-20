import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/storage/haptics_storage.dart';
import 'package:tfn/core/widgets/tfn_segmented_toggle.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/profile/screens/profile_screen.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_courses.dart';
import 'helpers/fake_haptics.dart';
import 'helpers/fake_notes.dart';

/// Automated widget tests for the Profile screen: the profile card, stat
/// tiles, and the Haptic feedback selector.
///
/// Pumped standalone (not the real `TfnApp`), same pattern as
/// `certifications_ui_test.dart` — the session is restored explicitly
/// against a `ProviderContainer` before the widget tree is built.
void main() {
  Future<Widget> buildTestApp(
    FakeHapticsStorage storage, {
    FakeNotesStorage? notes,
  }) async {
    final container = ProviderContainer(overrides: [
      ...loggedInAuthOverrides(),
      ...coursesOverrides(),
      ...hapticsOverrides(storage: storage),
      ...notesOverrides(storage: notes),
    ]);
    await container.read(authProvider.notifier).restoreSession();
    return UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: ProfileScreen()),
    );
  }

  /// The Haptic feedback mode currently selected: it is the second
  /// [TfnSegmentedToggle] on the page (Appearance is the first), and its
  /// options are in [HapticsMode] order (System, On, Off).
  HapticsMode selectedMode(WidgetTester tester) {
    final toggle = tester
        .widgetList<TfnSegmentedToggle>(find.byType(TfnSegmentedToggle))
        .last;
    return HapticsMode.values[toggle.selectedIndex];
  }

  testWidgets('shows the profile card, stats and account details',
      (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await buildTestApp(
      FakeHapticsStorage(),
      notes: FakeNotesStorage([testNote(id: '1'), testNote(id: '2')]),
    ));
    await tester.pumpAndSettle();

    // Profile card: initials, name, @username.
    expect(find.text('PS'), findsOneWidget);
    expect(find.text('Priya Singh'), findsOneWidget);

    // Stat tiles: the fake feed has one purchased course, no certificates
    // and the two notes saved above.
    expect(find.text('Courses'), findsOneWidget);
    expect(find.text('Certificates'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    // Sections and actions.
    for (final label in [
      'My notes',
      'Certifications',
      'Live calls',
      'Contact support',
      'Terms & Conditions',
      'Privacy policy',
      'Log out',
      'Delete my account',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets(
      'Haptic Feedback defaults to System when nothing has been saved yet',
      (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await buildTestApp(FakeHapticsStorage()));
    await tester.pumpAndSettle();

    expect(selectedMode(tester), HapticsMode.system);
  });

  testWidgets('Picking Off persists the choice', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = FakeHapticsStorage();
    await tester.pumpWidget(await buildTestApp(storage));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Off'));
    await tester.pumpAndSettle();

    expect(selectedMode(tester), HapticsMode.off);
    expect(storage.mode, HapticsMode.off);
  });

  testWidgets('A previously-saved "On" choice loads correctly', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = FakeHapticsStorage()..mode = HapticsMode.on;
    await tester.pumpWidget(await buildTestApp(storage));
    await tester.pumpAndSettle();

    expect(selectedMode(tester), HapticsMode.on);
  });
}
