import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/news/widgets/news_category_chips.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/news/models/news_model.dart';
import 'package:tfn/features/news/providers/news_provider.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_news.dart';

/// Builds a [ProviderContainer] wired to a logged-in session (so a Bearer
/// token exists for News's authenticated calls) plus [newsRepo] — used by
/// the [NewsFeedNotifier] logic tests below, which exercise pagination,
/// category selection, and error handling directly, without pumping a
/// widget tree.
Future<ProviderContainer> _buildLoggedInContainer(
  FakeNewsRepository newsRepo,
) async {
  final container = ProviderContainer(overrides: [
    ...loggedInAuthOverrides(),
    ...newsOverrides(repository: newsRepo),
  ]);
  addTearDown(container.dispose);
  await container.read(authProvider.notifier).restoreSession();
  return container;
}

/// A category pill inside the chip row (not the same word in a story card).
Finder _chip(String label) => find.descendant(
      of: find.byType(NewsCategoryChips),
      matching: find.text(label),
    );

void main() {
  group('NewsFeedNotifier', () {
    test('loads page 1 on the initial fetch', () async {
      final repo = FakeNewsRepository();
      final container = await _buildLoggedInContainer(repo);
      final notifier = container.read(newsFeedProvider.notifier);

      await notifier.loadInitial();

      expect(container.read(newsFeedProvider).articles, testNewsArticles);
      expect(container.read(newsFeedProvider).error, isNull);
    });

    test('loadMore appends the next page and stops once hasNextPage is false',
        () async {
      final repo = FakeNewsRepository()
        ..pages = {
          1: NewsPage(
            articles: [testNewsArticles[0]],
            currentPage: 1,
            lastPage: 2,
            hasNextPage: true,
          ),
          2: NewsPage(
            articles: [testNewsArticles[1]],
            currentPage: 2,
            lastPage: 2,
            hasNextPage: false,
          ),
        };
      final container = await _buildLoggedInContainer(repo);
      final notifier = container.read(newsFeedProvider.notifier);

      await notifier.loadInitial();
      expect(container.read(newsFeedProvider).articles.length, 1);
      expect(container.read(newsFeedProvider).hasNextPage, isTrue);

      await notifier.loadMore();
      var state = container.read(newsFeedProvider);
      expect(state.articles.length, 2);
      expect(state.hasNextPage, isFalse);

      // Once there's no next page, further calls are a no-op — page 2 is
      // never re-requested.
      await notifier.loadMore();
      state = container.read(newsFeedProvider);
      expect(state.articles.length, 2);
      expect(repo.lastRequestedPage, 2);
    });

    test(
        'selectCategory always triggers a fresh fetch with the given '
        'category id, never a client-side filter', () async {
      final repo = FakeNewsRepository();
      final container = await _buildLoggedInContainer(repo);
      final notifier = container.read(newsFeedProvider.notifier);

      await notifier.loadInitial();
      expect(repo.lastRequestedCategoryId, isNull);

      await notifier.selectCategory(2);
      expect(repo.lastRequestedCategoryId, 2);
      expect(container.read(newsFeedProvider).selectedCategoryId, 2);

      await notifier.selectCategory(null);
      expect(repo.lastRequestedCategoryId, isNull);
      expect(container.read(newsFeedProvider).selectedCategoryId, isNull);
    });

    test(
        'a 401 fetch error logs the session out instead of surfacing a '
        'News-specific error', () async {
      final repo = FakeNewsRepository()
        ..fetchNewsError =
            const ApiException(statusCode: 401, message: 'Unauthenticated.');
      final container = await _buildLoggedInContainer(repo);
      final notifier = container.read(newsFeedProvider.notifier);

      await notifier.loadInitial();

      expect(container.read(authProvider).status, AuthStatus.unauthenticated);
      expect(container.read(newsFeedProvider).error, isNull);
    });

    test('an empty page is a valid empty state, not an error', () async {
      final repo = FakeNewsRepository()
        ..pages = {
          1: const NewsPage(
              articles: [], currentPage: 1, lastPage: 1, hasNextPage: false),
        };
      final container = await _buildLoggedInContainer(repo);
      final notifier = container.read(newsFeedProvider.notifier);

      await notifier.loadInitial();

      final state = container.read(newsFeedProvider);
      expect(state.articles, isEmpty);
      expect(state.error, isNull);
    });
  });

  group('NewsScreen widget', () {
    testWidgets(
        'renders loaded articles + category chips, re-fetches on chip tap, '
        'filters by search, and opens/closes the detail screen',
        (tester) async {
      final repo = FakeNewsRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...communityChatOverrides(),
            ...newsOverrides(repository: repo),
            ...liveCallsOverrides(),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TfnNavItem, 'News'));
      await tester.pumpAndSettle();

      expect(_chip('All'), findsOneWidget);
      expect(_chip('RBI Policy'), findsOneWidget);
      expect(_chip('Forex'), findsOneWidget);

      final rbiHeadline = find.text('RBI Keeps Repo Rate Unchanged at 6.5%');
      expect(rbiHeadline, findsOneWidget);

      // Open the detail screen and come back — done first, while the feed
      // is still scrolled to the top, to avoid needing to scroll back to a
      // now-offscreen card later in the test. The RBI card's own image
      // pushes its title below the fold on the test viewport even at the
      // very top of the list, so it needs scrolling into view before it's
      // tappable, not just present in the tree.
      await tester.ensureVisible(rbiHeadline);
      await tester.pumpAndSettle();
      await tester.tap(rbiHeadline);
      await tester.pumpAndSettle();
      final detailPageView = find.byType(PageView);
      expect(detailPageView, findsOneWidget);
      expect(find.byIcon(Icons.access_time), findsOneWidget);
      expect(
        find.descendant(of: detailPageView, matching: find.text('RBI Policy')),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(PageView), findsNothing);
      expect(rbiHeadline, findsOneWidget);

      // The RBI card's image pushes the Forex card below the fold — the
      // lazy ListView hasn't built it yet, so scroll (not just ensureVisible)
      // to force it into the tree before asserting.
      final forexHeadline =
          find.text('USD/INR Forex Outlook: Rupee Holds Firm');
      await tester.scrollUntilVisible(
        forexHeadline,
        200.0,
        scrollable: find.byType(Scrollable).last,
      );
      expect(forexHeadline, findsOneWidget);

      // Category filtering is always a fresh network fetch, never a
      // client-side filter.
      await tester.tap(_chip('Forex'));
      await tester.pumpAndSettle();
      expect(repo.lastRequestedCategoryId, 2);

      // Search filters only over what's already loaded.
      await tester.enterText(find.byType(TextField), 'Nonexistent Topic');
      await tester.pumpAndSettle();
      expect(
        find.text('No loaded articles match "Nonexistent Topic".'),
        findsOneWidget,
      );

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(rbiHeadline, findsOneWidget);
    });

    testWidgets(
        'swiping the detail screen moves to the next/previous article in '
        'the currently loaded list', (tester) async {
      final repo = FakeNewsRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...communityChatOverrides(),
            ...newsOverrides(repository: repo),
            ...liveCallsOverrides(),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TfnNavItem, 'News'));
      await tester.pumpAndSettle();

      final rbiHeadline = find.text('RBI Keeps Repo Rate Unchanged at 6.5%');
      await tester.ensureVisible(rbiHeadline);
      await tester.pumpAndSettle();
      await tester.tap(rbiHeadline);
      await tester.pumpAndSettle();

      final pageView = find.byType(PageView);
      expect(
        find.descendant(
          of: pageView,
          matching: find.text('RBI Keeps Repo Rate Unchanged at 6.5%'),
        ),
        findsOneWidget,
      );

      // Swipe left — moves to the next article (Forex). A fling (not a
      // plain drag) reliably crosses PageView's page-turn velocity
      // threshold regardless of exact distance.
      await tester.fling(pageView, const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: pageView,
          matching: find.text('USD/INR Forex Outlook: Rupee Holds Firm'),
        ),
        findsOneWidget,
      );

      // Swipe right — moves back to the first article (RBI).
      await tester.fling(pageView, const Offset(400, 0), 1000);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: pageView,
          matching: find.text('RBI Keeps Repo Rate Unchanged at 6.5%'),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'renders an article with no image, no category, and no published '
        'date without crashing, and hides the chip row when there are no '
        'categories', (tester) async {
      final repo = FakeNewsRepository()
        ..pages = {
          1: const NewsPage(
            articles: [
              News(
                id: 99,
                title: 'Untitled backend edge case',
                content: 'Body text with nothing else set.',
              ),
            ],
            currentPage: 1,
            lastPage: 1,
            hasNextPage: false,
          ),
        }
        ..categories = [];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...communityChatOverrides(),
            ...newsOverrides(repository: repo),
            ...liveCallsOverrides(),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(TfnNavItem, 'News'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Untitled backend edge case'), findsOneWidget);
      expect(find.text('Date unavailable'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(NewsCategoryChips),
              matching: find.byType(InkWell)),
          findsNothing);
    });
  });
}
