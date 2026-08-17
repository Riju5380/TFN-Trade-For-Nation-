import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/courses/screens/certifications_screen.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_courses.dart';

/// Automated widget test for the Certifications screen (REQUIREMENTS.md §6):
/// `GET /certificates` never returns a still-pending certificate, but does
/// return both approved and rejected ones — this screen has no separate
/// pending state to filter out, just those two outcomes to render.
void main() {
  /// Builds the screen against a pre-authenticated [ProviderContainer].
  ///
  /// Unlike `courses_ui_test.dart` (which pumps the real `TfnApp`, whose
  /// splash screen calls `restoreSession()`), this screen is pumped
  /// standalone — so the session must be restored explicitly, before the
  /// widget tree (and its `certificatesProvider`'s one-shot initial fetch)
  /// is ever built, otherwise that fetch runs with no token and never retries.
  Future<Widget> buildTestApp(FakeCourseRepository repo) async {
    final container = ProviderContainer(overrides: [
      ...loggedInAuthOverrides(),
      ...coursesOverrides(repository: repo),
    ]);
    await container.read(authProvider.notifier).restoreSession();
    return UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: CertificationsScreen()),
    );
  }

  testWidgets('Shows the empty state when there are no approved certificates',
      (tester) async {
    final repo = FakeCourseRepository();
    await tester.pumpWidget(await buildTestApp(repo));
    await tester.pumpAndSettle();

    expect(find.text('No certificates yet'), findsOneWidget);
    expect(find.text('Equity Trading Fundamentals'), findsNothing);
  });

  testWidgets('Lists every approved certificate the backend returns',
      (tester) async {
    final repo = FakeCourseRepository()..certificates = [testCertificate];
    await tester.pumpWidget(await buildTestApp(repo));
    await tester.pumpAndSettle();

    expect(find.text('No certificates yet'), findsNothing);
    expect(find.text('Equity Trading Fundamentals'), findsOneWidget);
    expect(find.text('TFN-2026-000042'), findsOneWidget);
  });

  testWidgets(
      'Shows a mix of approved and rejected certificates distinctly',
      (tester) async {
    final repo = FakeCourseRepository()
      ..certificates = [testCertificate, testRejectedCertificate];
    await tester.pumpWidget(await buildTestApp(repo));
    await tester.pumpAndSettle();

    expect(find.text('Equity Trading Fundamentals'), findsOneWidget);
    expect(find.text('TFN-2026-000042'), findsOneWidget);

    expect(find.text('Options Trading 101'), findsOneWidget);
    expect(
      find.text('Score does not match your submitted exam attempt.'),
      findsOneWidget,
    );
    // The rejected tile has no downloadable file, so it isn't tappable.
    final rejectedTile =
        tester.widget<ListTile>(find.widgetWithText(ListTile, 'Options Trading 101'));
    expect(rejectedTile.onTap, isNull);
  });

  testWidgets(
      'Pull-to-refresh re-fetches the certificate list, even from '
      'the empty state', (tester) async {
    final repo = FakeCourseRepository();
    await tester.pumpWidget(await buildTestApp(repo));
    await tester.pumpAndSettle();

    expect(find.text('No certificates yet'), findsOneWidget);

    // Simulate an admin approving a certificate between the initial load and
    // a pull-to-refresh.
    repo.certificates = [testCertificate];
    await tester.fling(
        find.byType(RefreshIndicator), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Equity Trading Fundamentals'), findsOneWidget);
  });
}
