import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tfn/features/courses/models/course_model.dart';
import 'package:tfn/features/courses/providers/courses_provider.dart';
import 'package:tfn/features/courses/screens/course_detail_screen.dart';
import 'package:tfn/features/courses/screens/courses_screen.dart';
import 'package:tfn/features/courses/widgets/certificate_card.dart';
import 'package:tfn/features/courses/widgets/course_card.dart';
import 'package:tfn/features/courses/widgets/module_tile.dart';
import 'package:tfn/mock_data/courses.dart';

/// Automated widget test for the Courses feature (REQUIREMENTS.md §6):
/// Explore/Purchased sub-tabs, purchasing, module completion, and the
/// certificate admin-approval gate.
void main() {
  // Only course_1 (pre-purchased) and course_2 are seeded here — real
  // course thumbnails are network images (picsum.photos) the test sandbox
  // can't reach, so keeping the catalog small avoids rendering more
  // thumbnails than necessary for these assertions.
  Widget buildTestApp() {
    final router = GoRouter(
      initialLocation: '/courses',
      routes: [
        GoRoute(
          path: '/courses',
          builder: (context, state) => const CoursesScreen(),
          routes: [
            GoRoute(
              path: 'detail',
              builder: (context, state) =>
                  CourseDetailScreen(course: state.extra as Course),
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        coursesProvider.overrideWith((ref) => CoursesNotifier.seeded([
              mockCourses.firstWhere((c) => c.id == 'course_1'),
              mockCourses.firstWhere((c) => c.id == 'course_2'),
            ])),
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  testWidgets(
      'Explore Courses lists unpurchased courses; course_1 (pre-purchased) is not among them',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Explore Courses'), findsOneWidget);
    expect(find.widgetWithText(CourseCard, 'Options Trading Masterclass'),
        findsOneWidget);
    expect(find.widgetWithText(CourseCard, 'Equity Trading Fundamentals'),
        findsNothing);

    // Switch to Purchased Courses — course_1 is pre-purchased (mock_data).
    await tester.tap(find.text('Purchased Courses'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(CourseCard, 'Equity Trading Fundamentals'),
        findsOneWidget);
  });

  testWidgets(
      'Purchasing a course from its detail screen moves it into Purchased Courses',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await tester
        .tap(find.widgetWithText(CourseCard, 'Options Trading Masterclass'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Buy Course'), findsOneWidget);
    await tester.tap(find.textContaining('Buy Course'));
    await tester.pumpAndSettle();

    // Buy button is gone; module checklist is now interactive.
    expect(find.textContaining('Buy Course'), findsNothing);
    expect(find.byType(ModuleTile), findsWidgets);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Now purchased, so it's gone from Explore and shows up in Purchased instead.
    expect(find.widgetWithText(CourseCard, 'Options Trading Masterclass'),
        findsNothing);

    // Confirm the underlying provider state moved course_2 into "purchased"
    // (checked directly rather than by scrolling the list into view, since
    // scrolling further would force-load more picsum.photos thumbnails and
    // the test sandbox has no real network access).
    final container =
        ProviderScope.containerOf(tester.element(find.byType(CoursesScreen)));
    expect(container.read(purchasedCoursesProvider).map((c) => c.id),
        contains('course_2'));
  });

  testWidgets(
      'Completed + purchased course shows a certificate pending admin approval, togglable via demo button',
      (WidgetTester tester) async {
    // Regression width for the "right overflowed by 6.9px" bug in
    // CertificateCard: the default 800x600 test surface is much wider than a
    // real phone, so it never exposed the RenderFlex overflow between the
    // disabled Download button and the "Demo: revoke approval" label. Narrow
    // the surface to a real phone width so this test would have caught it.
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Purchased Courses'));
    await tester.pumpAndSettle();
    await tester
        .tap(find.widgetWithText(CourseCard, 'Equity Trading Fundamentals'));
    await tester.pumpAndSettle();

    expect(find.text('Certificate pending admin approval'), findsOneWidget);
    expect(find.byType(CertificateCard), findsOneWidget);

    await tester.ensureVisible(find.text('Demo: approve now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo: approve now'));
    await tester.pumpAndSettle();

    expect(find.text('Certificate approved'), findsOneWidget);
    await tester.ensureVisible(find.text('Download'));
    expect(find.text('Download'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Search bar and dynamic category chips filter Explore Courses (and carry over to Purchased Courses)',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    // Dynamic category chips derived from the (seeded) catalog: Equity + Options.
    expect(find.widgetWithText(FilterChip, 'All'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Equity'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Options'), findsOneWidget);

    // 1. Search narrows Explore Courses to the matching title.
    await tester.enterText(find.byType(TextField), 'options');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(CourseCard, 'Options Trading Masterclass'),
        findsOneWidget);

    // Clear search via the suffix clear icon.
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.text('No courses match your search or filter.'), findsNothing);

    // 2. Selecting the "Equity" category chip filters Explore Courses down
    //    to nothing (course_1, the only Equity course, is pre-purchased).
    await tester.tap(find.widgetWithText(FilterChip, 'Equity'));
    await tester.pumpAndSettle();
    expect(
        find.text('No courses match your search or filter.'), findsOneWidget);

    // 3. The same category filter carries over to Purchased Courses, where
    //    course_1 (Equity, purchased) now matches.
    await tester.tap(find.text('Purchased Courses'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(CourseCard, 'Equity Trading Fundamentals'),
        findsOneWidget);
  });
}
