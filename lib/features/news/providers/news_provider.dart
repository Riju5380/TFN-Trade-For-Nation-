/// Riverpod provider for the News feed.
///
/// Replaces the Phase 1 static mock list with a real, paginated feed backed
/// by [NewsRepository] (see `NEWS_API_APP_DEVELOPER_GUIDE.md`). Category
/// selection always triggers a fresh network request here — the backend
/// does not support client-side category filtering.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/news_model.dart';
import '../repository/news_repository.dart';

/// The News feed's current state: the articles loaded so far for the active
/// category filter, pagination position, and loading/error flags.
class NewsFeedState {
  /// Articles loaded so far, oldest-page-first (i.e. in server order).
  final List<News> articles;

  /// The last page number successfully fetched. `0` before any fetch.
  final int currentPage;

  /// Whether another page can be fetched (mirrors `links.next != null`).
  final bool hasNextPage;

  /// True while an initial load or refresh is in flight (replaces the list).
  final bool isLoading;

  /// True while a next-page fetch is in flight (appends to the list).
  final bool isLoadingMore;

  /// The most recent non-401 fetch error message, or `null`.
  final String? error;

  /// The active `category_id` filter, or `null` for "All".
  final int? selectedCategoryId;

  /// Constructs a [NewsFeedState].
  const NewsFeedState({
    this.articles = const [],
    this.currentPage = 0,
    this.hasNextPage = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.selectedCategoryId,
  });

  /// Copies this state, replacing only the fields passed in.
  ///
  /// Pass [clearError]/[clearCategory] `true` to explicitly reset those
  /// fields to `null` (a plain `null` argument otherwise means "keep the
  /// current value", per the usual `copyWith` convention).
  NewsFeedState copyWith({
    List<News>? articles,
    int? currentPage,
    bool? hasNextPage,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
    int? selectedCategoryId,
    bool clearCategory = false,
  }) {
    return NewsFeedState(
      articles: articles ?? this.articles,
      currentPage: currentPage ?? this.currentPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
    );
  }
}

/// [StateNotifier] managing [NewsFeedState] — the News screen watches this
/// instead of calling [NewsRepository] directly.
class NewsFeedNotifier extends StateNotifier<NewsFeedState> {
  final NewsRepository _repository;
  final Ref _ref;

  /// Constructs a [NewsFeedNotifier] and immediately loads page 1.
  NewsFeedNotifier(this._repository, this._ref) : super(const NewsFeedState()) {
    loadInitial();
  }

  /// Fetches page 1 for the current category filter, replacing the feed.
  /// Called once when the provider is first created.
  Future<void> loadInitial() => _fetchFirstPage(showLoading: true);

  /// Re-fetches page 1 for the current category filter (pull-to-refresh).
  Future<void> refresh() => _fetchFirstPage(showLoading: false);

  /// Switches the active category filter and re-fetches page 1 — per the
  /// API guide, category filtering must always be a fresh network call,
  /// never a client-side filter over an already-fetched list.
  Future<void> selectCategory(int? categoryId) async {
    state = state.copyWith(
      selectedCategoryId: categoryId,
      clearCategory: categoryId == null,
    );
    await _fetchFirstPage(showLoading: true);
  }

  /// Fetches the next page and appends it to [NewsFeedState.articles].
  ///
  /// A no-op while a load is already in flight or once [hasNextPage] is
  /// false — safe to call repeatedly from a scroll listener.
  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasNextPage) return;
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final page = await _repository.fetchNews(
        categoryId: state.selectedCategoryId,
        page: state.currentPage + 1,
        token: token,
      );
      state = state.copyWith(
        articles: [...state.articles, ...page.articles],
        currentPage: page.currentPage,
        hasNextPage: page.hasNextPage,
        isLoadingMore: false,
      );
    } on ApiException catch (e) {
      await _handleError(e);
      state = state.copyWith(isLoadingMore: false);
    }
  }

  /// Shared implementation for [loadInitial]/[refresh]/[selectCategory] —
  /// all three fetch page 1 and replace the current article list.
  Future<void> _fetchFirstPage({required bool showLoading}) async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoading: showLoading, clearError: true);
    try {
      final page = await _repository.fetchNews(
        categoryId: state.selectedCategoryId,
        page: 1,
        token: token,
      );
      state = state.copyWith(
        articles: page.articles,
        currentPage: page.currentPage,
        hasNextPage: page.hasNextPage,
        isLoading: false,
      );
    } on ApiException catch (e) {
      await _handleError(e);
      state = state.copyWith(isLoading: false);
    }
  }

  /// A `401` uses the app's existing "session expired, please log back in"
  /// flow (logging out, which the router's auth redirect then acts on) —
  /// per the API guide's checklist, News never shows its own session-expired
  /// screen. Any other error is surfaced inline via [NewsFeedState.error].
  Future<void> _handleError(ApiException error) async {
    if (error.statusCode == 401) {
      await _ref.read(authProvider.notifier).logout();
      return;
    }
    state = state.copyWith(error: error.message);
  }
}

/// Provider exposing the News feed's [NewsFeedState] and [NewsFeedNotifier].
final newsFeedProvider =
    StateNotifierProvider<NewsFeedNotifier, NewsFeedState>((ref) {
  return NewsFeedNotifier(ref.watch(newsRepositoryProvider), ref);
});
