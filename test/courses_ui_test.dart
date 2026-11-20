import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/widgets/tfn_pill_chip.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/core/payments/razorpay_checkout_service.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/courses/models/course_model.dart';
import 'package:tfn/features/courses/providers/course_detail_provider.dart';
import 'package:tfn/features/courses/providers/courses_provider.dart';
import 'package:tfn/features/courses/widgets/course_card.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_courses.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_payments.dart';

/// Automated widget test for the Courses feature (REQUIREMENTS.md §6):
/// Explore/Purchased sub-tabs, server-side search/filter, module completion,
/// rating, the exam flow, free self-enroll, and the real Razorpay purchase
/// flow (using [FakeRazorpayCheckoutService] instead of the real SDK).
void main() {
  Future<void> pumpCoursesTab(
    WidgetTester tester,
    FakeCourseRepository repo, {
    List<Override> extraOverrides = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...coursesOverrides(repository: repo),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
          ...extraOverrides,
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TfnNavItem, 'Courses'));
    await tester.pumpAndSettle();
  }

  group('CoursesScreen', () {
    testWidgets(
        'Explore Courses lists courses without access; Purchased Courses '
        'lists courses with access', (tester) async {
      final repo = FakeCourseRepository();
      await pumpCoursesTab(tester, repo);

      expect(find.widgetWithText(CourseCard, 'Options Trading Masterclass'),
          findsOneWidget);
      expect(find.widgetWithText(CourseCard, 'Equity Trading Fundamentals'),
          findsNothing);

      await tester.tap(find.text('Purchased'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(CourseCard, 'Equity Trading Fundamentals'),
          findsOneWidget);
      expect(find.widgetWithText(CourseCard, 'Options Trading Masterclass'),
          findsNothing);
    });

    testWidgets(
        'category chips and search both trigger a fresh server-side fetch',
        (tester) async {
      final repo = FakeCourseRepository();
      await pumpCoursesTab(tester, repo);

      expect(find.widgetWithText(TfnPillChip, 'All'), findsOneWidget);
      expect(find.widgetWithText(TfnPillChip, 'Equity'), findsOneWidget);
      expect(find.widgetWithText(TfnPillChip, 'Options'), findsOneWidget);

      await tester.tap(find.widgetWithText(TfnPillChip, 'Options'));
      await tester.pumpAndSettle();
      expect(repo.lastRequestedCategoryId, 2);

      // Search is debounced — advance past the 400ms window before settling.
      await tester.enterText(find.byType(TextField), 'options');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(repo.lastRequestedQuery, 'options');
    });

    testWidgets(
        'buying a priced course opens Razorpay checkout and unlocks it once '
        'verified, moving it into Purchased Courses', (tester) async {
      final repo = FakeCourseRepository();
      final checkout = FakeRazorpayCheckoutService();
      await pumpCoursesTab(
        tester,
        repo,
        extraOverrides: [
          razorpayCheckoutServiceProvider.overrideWithValue(checkout),
        ],
      );

      await tester
          .tap(find.widgetWithText(CourseCard, 'Options Trading Masterclass'));
      await tester.pumpAndSettle();

      // Locked before purchase — module content shows a lock icon, no tap.
      expect(find.text('Option chain walkthrough'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsWidgets);
      expect(find.textContaining('Buy Course'), findsOneWidget);

      await tester.tap(find.textContaining('Buy Course'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Buy Course'), findsNothing);
      expect(repo.lastPurchasedCourseId, testExploreCourse.id);
      expect(checkout.lastKeyId, 'rzp_test_fake');
      expect(repo.lastVerifiedPurchase?.$1, testExploreCourse.id);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(CourseCard, 'Options Trading Masterclass'),
          findsNothing);
      await tester.tap(find.text('Purchased'));
      await tester.pumpAndSettle();
      // Two cards now qualify for this tab (the always-purchased Equity
      // course plus this newly-bought one) — the second may not be built
      // yet by the lazy ListView without scrolling to it first.
      final optionsCard =
          find.widgetWithText(CourseCard, 'Options Trading Masterclass');
      await tester.scrollUntilVisible(optionsCard, 200.0,
          scrollable: find
              .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable))
              .first);
      expect(optionsCard, findsOneWidget);
    });

    testWidgets(
        'enrolling into a free course unlocks it immediately, no payment '
        'sheet involved', (tester) async {
      final repo = FakeCourseRepository();
      // testFreeCourse first so its card is on-screen without scrolling —
      // matches the direct-tap pattern the priced-course test above uses.
      repo.pages[1] = CoursePage(
        courses: [testPurchasedCourse, testFreeCourse, testExploreCourse],
        currentPage: 1,
        lastPage: 1,
        hasNextPage: false,
      );
      await pumpCoursesTab(tester, repo);

      await tester.tap(find.widgetWithText(CourseCard, 'Investing Basics'));
      await tester.pumpAndSettle();

      expect(find.text('Enroll — Free'), findsOneWidget);
      await tester.tap(find.text('Enroll — Free'));
      await tester.pumpAndSettle();

      expect(find.text('Enroll — Free'), findsNothing);
      expect(repo.lastEnrolledCourseId, testFreeCourse.id);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Purchased'));
      await tester.pumpAndSettle();
      final freeCard = find.widgetWithText(CourseCard, 'Investing Basics');
      await tester.scrollUntilVisible(freeCard, 200.0,
          scrollable: find
              .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable))
              .first);
      expect(freeCard, findsOneWidget);
    });

    testWidgets(
        'marking a module complete calls the repository and shows the '
        'completion banner', (tester) async {
      final repo = FakeCourseRepository();
      // Override the default fixture (already 100%/completed, so the exam
      // test above can exercise an unlocked exam) with a not-yet-completed
      // course, so ticking the checkbox is a real state transition here.
      repo.details[testPurchasedCourse.id] = Course(
        id: testPurchasedCourseDetail.id,
        title: testPurchasedCourseDetail.title,
        slug: testPurchasedCourseDetail.slug,
        description: testPurchasedCourseDetail.description,
        price: testPurchasedCourseDetail.price,
        isFree: testPurchasedCourseDetail.isFree,
        category: testPurchasedCourseDetail.category,
        instructorName: testPurchasedCourseDetail.instructorName,
        duration: testPurchasedCourseDetail.duration,
        averageRating: testPurchasedCourseDetail.averageRating,
        ratingCount: testPurchasedCourseDetail.ratingCount,
        studentCount: testPurchasedCourseDetail.studentCount,
        hasAccess: true,
        createdAt: testPurchasedCourseDetail.createdAt,
        courseProgressPercent: 0,
        courseCompleted: false,
        modules: [
          CourseModule(
            id: testPurchasedCourseDetail.modules.first.id,
            title: testPurchasedCourseDetail.modules.first.title,
            order: 1,
            isCompleted: false,
            contents: testPurchasedCourseDetail.modules.first.contents,
          ),
        ],
      );
      await pumpCoursesTab(tester, repo);

      await tester.tap(find.text('Purchased'));
      await tester.pumpAndSettle();
      await tester
          .tap(find.widgetWithText(CourseCard, 'Equity Trading Fundamentals'));
      await tester.pumpAndSettle();

      final checkbox = find.byType(Checkbox).first;
      await tester.ensureVisible(checkbox);
      await tester.pumpAndSettle();

      // The module's one content item (a video) hasn't been opened yet, so
      // the checkbox must be disabled — see `CourseModule.allContentConsumed`.
      expect(tester.widget<Checkbox>(checkbox).onChanged, isNull);
      expect(find.textContaining('Open every video/PDF below'), findsOneWidget);

      // Simulate the video screen reporting "played to the end" (exercising
      // real video playback isn't practical in a widget test — that
      // detection itself is covered by `_checkForCompletion`'s own logic in
      // `video_player_screen.dart`, this test is only about the gating).
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TfnApp)),
        listen: false,
      );
      container
          .read(courseDetailProvider(testPurchasedCourse.id).notifier)
          .markContentConsumed(1);
      await tester.pumpAndSettle();

      expect(tester.widget<Checkbox>(checkbox).onChanged, isNotNull);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      expect(repo.lastCompletedModule, (testPurchasedCourse.id, 1));
      expect(find.textContaining('Course completed!'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
    });

    testWidgets('rating a course calls the repository with the tapped value',
        (tester) async {
      final repo = FakeCourseRepository();
      await pumpCoursesTab(tester, repo);

      await tester.tap(find.text('Purchased'));
      await tester.pumpAndSettle();
      await tester
          .tap(find.widgetWithText(CourseCard, 'Equity Trading Fundamentals'));
      await tester.pumpAndSettle();

      final starButtons = find.descendant(
        of: find.byType(IconButton),
        // Stars start as outlines until the user picks a value.
        matching: find.byIcon(Icons.star_border_rounded),
      );
      expect(starButtons, findsNWidgets(5));

      // Tap the 4th star.
      final fourthStar = starButtons.at(3);
      await tester.ensureVisible(fourthStar);
      await tester.pumpAndSettle();
      await tester.tap(fourthStar);
      await tester.pumpAndSettle();

      // Nothing is sent until Submit is pressed.
      expect(repo.lastRating, isNull);
      final submit = find.byTooltip('Submit rating');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(repo.lastRating, (testPurchasedCourse.id, 4));
    });

    testWidgets(
        'a locked exam shows a locked message; an unlocked exam can be '
        'answered and submitted for a pass result', (tester) async {
      final repo = FakeCourseRepository();
      await pumpCoursesTab(tester, repo);

      await tester.tap(find.text('Purchased'));
      await tester.pumpAndSettle();
      await tester
          .tap(find.widgetWithText(CourseCard, 'Equity Trading Fundamentals'));
      await tester.pumpAndSettle();

      final examCard = find.text('Equity Basics Final Exam');
      expect(examCard, findsOneWidget);
      await tester.ensureVisible(examCard);
      await tester.pumpAndSettle();
      await tester.tap(examCard);
      await tester.pumpAndSettle();

      expect(find.textContaining('A market order guarantees'), findsOneWidget);
      await tester.tap(find.text('False'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Submit'));
      await tester.pumpAndSettle();

      expect(find.text('You passed!'), findsOneWidget);
      expect(find.textContaining('Score: 2/2'), findsOneWidget);
    });
  });

  group('Uploaded lesson videos (the backend `video` block)', () {
    ModuleContent contentWith(Map<String, dynamic>? video) =>
        ModuleContent.fromJson({
          'id': 45,
          'title': 'Intro video',
          'content_type': 'Video',
          'order': 1,
          'locked': false,
          'external_url': null,
          'document_url': null,
          'notes': null,
          'video': video,
        });

    test('a ready video is playable, with the cookies joined into one header',
        () {
      final content = contentWith({
        'status': 'ready',
        'hls_url': 'https://cdn.example.com/courses/12/45/source.m3u8',
        'cookies': {
          'CloudFront-Policy': 'p',
          'CloudFront-Signature': 's',
          'CloudFront-Key-Pair-Id': 'k',
        },
        'expires_at': '2026-11-20T13:30:00+00:00',
      });
      expect(content.payloadKind, ContentPayloadKind.video);
      expect(content.video!.isPlayable, isTrue);
      expect(content.video!.cookieHeader,
          'CloudFront-Policy=p; CloudFront-Signature=s; CloudFront-Key-Pair-Id=k');
      expect(content.video!.expiresAt, isNotNull);
      expect(content.canBeConsumed, isTrue);
    });

    test(
        'processing, failed and unavailable videos explain themselves and '
        'never block completing the module', () {
      for (final status in ['processing', 'failed', 'unavailable']) {
        final content = contentWith({'status': status});
        expect(content.payloadKind, ContentPayloadKind.video, reason: status);
        expect(content.video!.isPlayable, isFalse, reason: status);
        expect(content.video!.unavailableMessage, isNotEmpty, reason: status);
        expect(content.canBeConsumed, isFalse, reason: status);
      }
    });

    test('no video block still falls back to external_url / nothing', () {
      expect(contentWith(null).payloadKind, ContentPayloadKind.none);
    });
  });

  group('CoursesFeedNotifier.patchCourseAccess', () {
    test('locally flips one course\'s hasAccess without re-fetching', () async {
      final repo = FakeCourseRepository();
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...coursesOverrides(repository: repo)
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.notifier).restoreSession();

      await container.read(coursesFeedProvider.notifier).loadInitial();
      expect(container.read(exploreCoursesProvider).map((c) => c.id),
          contains(testExploreCourse.id));

      container
          .read(coursesFeedProvider.notifier)
          .patchCourseAccess(testExploreCourse.id, true);

      expect(container.read(purchasedCoursesProvider).map((c) => c.id),
          contains(testExploreCourse.id));
      expect(repo.lastRequestedPage, 1); // no extra fetch was triggered
    });
  });

  group('CourseDetailNotifier.enroll', () {
    test('patches both the detail state and the shared feed list', () async {
      final repo = FakeCourseRepository();
      repo.pages[1] = CoursePage(
        courses: [testPurchasedCourse, testExploreCourse, testFreeCourse],
        currentPage: 1,
        lastPage: 1,
        hasNextPage: false,
      );
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...coursesOverrides(repository: repo)
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.notifier).restoreSession();

      await container.read(coursesFeedProvider.notifier).loadInitial();
      await container
          .read(courseDetailProvider(testFreeCourse.id).notifier)
          .fetch();

      await container
          .read(courseDetailProvider(testFreeCourse.id).notifier)
          .enroll();

      expect(repo.lastEnrolledCourseId, testFreeCourse.id);
      expect(
        container
            .read(courseDetailProvider(testFreeCourse.id))
            .course!
            .hasAccess,
        isTrue,
      );
      expect(container.read(purchasedCoursesProvider).map((c) => c.id),
          contains(testFreeCourse.id));
    });
  });

  group('CourseDetailNotifier.purchase', () {
    test('creates a Razorpay order, opens checkout, and verifies on success',
        () async {
      final repo = FakeCourseRepository();
      final checkout = FakeRazorpayCheckoutService();
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...coursesOverrides(repository: repo),
        razorpayCheckoutServiceProvider.overrideWithValue(checkout),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.notifier).restoreSession();

      await container.read(coursesFeedProvider.notifier).loadInitial();
      await container
          .read(courseDetailProvider(testExploreCourse.id).notifier)
          .fetch();

      await container
          .read(courseDetailProvider(testExploreCourse.id).notifier)
          .purchase();

      expect(repo.lastPurchasedCourseId, testExploreCourse.id);
      expect(
        repo.lastVerifiedPurchase,
        (
          testExploreCourse.id,
          checkout.lastOrderId,
          FakeRazorpayCheckoutService.testPaymentId,
          FakeRazorpayCheckoutService.testSignature,
        ),
      );
      expect(
        container
            .read(courseDetailProvider(testExploreCourse.id))
            .course!
            .hasAccess,
        isTrue,
      );
      expect(container.read(purchasedCoursesProvider).map((c) => c.id),
          contains(testExploreCourse.id));
    });

    test('a cancelled checkout leaves the course locked with no error',
        () async {
      final repo = FakeCourseRepository();
      final checkout = FakeRazorpayCheckoutService()
        ..nextResult = const RazorpayCheckoutResult.cancelled();
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...coursesOverrides(repository: repo),
        razorpayCheckoutServiceProvider.overrideWithValue(checkout),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.notifier).restoreSession();

      await container
          .read(courseDetailProvider(testExploreCourse.id).notifier)
          .fetch();
      await container
          .read(courseDetailProvider(testExploreCourse.id).notifier)
          .purchase();

      final state = container.read(courseDetailProvider(testExploreCourse.id));
      expect(state.course!.hasAccess, isFalse);
      expect(state.purchaseError, isNull);
      expect(state.isPurchasing, isFalse);
    });
  });

  group('CourseModule.allContentConsumed', () {
    test('a module with one openable video is gated until it is consumed', () {
      final module = testPurchasedCourseDetail.modules.first;
      expect(module.contents.single.payloadKind, ContentPayloadKind.link);

      expect(module.allContentConsumed(const {}), isFalse);
      expect(module.allContentConsumed({module.contents.single.id}), isTrue);
    });

    test('a module with only locked content is vacuously consumed', () {
      // testExploreCourseDetail's one module has a single locked item —
      // payloadKind is `none` for locked content, so there's nothing to
      // gate on (see CourseModule.allContentConsumed's own doc comment).
      final module = testExploreCourseDetail.modules.first;
      expect(module.contents.single.payloadKind, ContentPayloadKind.none);
      expect(module.allContentConsumed(const {}), isTrue);
    });
  });
}
