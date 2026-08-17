/// Test doubles for the News feature — no real network touched by any
/// widget test that uses these.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/news/models/news_model.dart';
import 'package:tfn/features/news/repository/news_repository.dart';

/// Canned articles returned by [FakeNewsRepository]'s happy-path page 1.
final testNewsArticles = [
  News(
    id: 1,
    title: 'RBI Keeps Repo Rate Unchanged at 6.5%',
    content: 'The Reserve Bank of India held its policy rate steady today...',
    imageUrl: 'https://example.com/rbi.jpg',
    category: 'RBI Policy',
    publishedAt: DateTime(2026, 8, 9, 14, 30),
  ),
  News(
    id: 2,
    title: 'USD/INR Forex Outlook: Rupee Holds Firm',
    content: 'The rupee held steady ahead of the US Fed rate decision...',
    imageUrl: null,
    category: 'Forex',
    publishedAt: DateTime(2026, 8, 8, 9, 15),
  ),
];

/// The canned category list returned by [FakeNewsRepository.fetchCategories].
final testNewsCategories = [
  const NewsCategory(id: 1, name: 'RBI Policy'),
  const NewsCategory(id: 2, name: 'Forex'),
];

/// In-memory [NewsRepository] fake. Defaults to a happy path — set a
/// `*Error` field to make that call throw instead, or replace [pages]/
/// [categories] to control exactly what's returned.
class FakeNewsRepository implements NewsRepository {
  /// Set to make [fetchNews] throw instead of succeeding.
  ApiException? fetchNewsError;

  /// Set to make [fetchCategories] throw instead of succeeding.
  ApiException? fetchCategoriesError;

  /// Pages returned by [fetchNews], keyed by page number. Page 1 defaults to
  /// [testNewsArticles] with no further pages.
  Map<int, NewsPage> pages = {
    1: NewsPage(
      articles: testNewsArticles,
      currentPage: 1,
      lastPage: 1,
      hasNextPage: false,
    ),
  };

  /// The category list [fetchCategories] returns.
  List<NewsCategory> categories = testNewsCategories;

  /// The most recent `category_id` a screen requested (`null` for "All").
  int? lastRequestedCategoryId;

  /// The most recent page number a screen requested.
  int? lastRequestedPage;

  @override
  Future<NewsPage> fetchNews({
    int? categoryId,
    int page = 1,
    required String token,
  }) async {
    lastRequestedCategoryId = categoryId;
    lastRequestedPage = page;
    if (fetchNewsError != null) throw fetchNewsError!;
    return pages[page] ??
        const NewsPage(
            articles: [], currentPage: 1, lastPage: 1, hasNextPage: false);
  }

  @override
  Future<List<NewsCategory>> fetchCategories({required String token}) async {
    if (fetchCategoriesError != null) throw fetchCategoriesError!;
    return categories;
  }
}

/// Provider overrides for a test that should see [repository]'s canned News
/// data — combine with `loggedInAuthOverrides()` from `fake_auth.dart` so a
/// session token exists (News repository calls require one).
List<Override> newsOverrides({FakeNewsRepository? repository}) {
  return [
    newsRepositoryProvider
        .overrideWithValue(repository ?? FakeNewsRepository()),
  ];
}
