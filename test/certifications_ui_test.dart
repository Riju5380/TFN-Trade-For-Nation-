import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/courses/providers/courses_provider.dart';
import 'package:tfn/features/courses/screens/certifications_screen.dart';
import 'package:tfn/mock_data/courses.dart';

/// Automated widget test for the Certifications screen (REQUIREMENTS.md §6):
/// only courses with an admin-approved certificate should appear here.
void main() {
  Widget buildTestApp() {
    return const ProviderScope(
      child: MaterialApp(home: CertificationsScreen()),
    );
  }

  testWidgets('Shows the empty state when no certificates are approved yet',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    // course_1 is pre-purchased and fully completed (mock_data) but its
    // certificate starts un-approved, so it should NOT appear here yet.
    expect(find.text('No certificates yet'), findsOneWidget);
    expect(find.text('Equity Trading Fundamentals'), findsNothing);
  });

  testWidgets(
      'Approving a certificate makes it appear on the Certifications page',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
        tester.element(find.byType(CertificationsScreen)));
    container
        .read(coursesProvider.notifier)
        .toggleCertificateApproval('course_1');
    await tester.pumpAndSettle();

    expect(find.text('No certificates yet'), findsNothing);
    expect(find.text('Equity Trading Fundamentals'), findsOneWidget);
    expect(
        find.textContaining(
            mockCourses.firstWhere((c) => c.id == 'course_1').instructor),
        findsOneWidget);

    // Revoking approval removes it again.
    container
        .read(coursesProvider.notifier)
        .toggleCertificateApproval('course_1');
    await tester.pumpAndSettle();
    expect(find.text('Equity Trading Fundamentals'), findsNothing);
    expect(find.text('No certificates yet'), findsOneWidget);
  });

  testWidgets(
      'Tapping the disabled Download button does nothing and does not throw',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
        tester.element(find.byType(CertificationsScreen)));
    container
        .read(coursesProvider.notifier)
        .toggleCertificateApproval('course_1');
    await tester.pumpAndSettle();

    final downloadButton = tester.widget<IconButton>(find.byType(IconButton));
    expect(downloadButton.onPressed, isNull);

    // Tapping falls through to whatever sits behind the disabled button —
    // there must be nothing there that reacts (e.g. no navigation attempt),
    // so the tile and screen stay exactly as they were.
    await tester.tap(find.byIcon(Icons.download_rounded), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(CertificationsScreen), findsOneWidget);
    expect(find.text('Equity Trading Fundamentals'), findsOneWidget);
  });
}
