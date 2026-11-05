/// Riverpod provider for the Courses feed.
///
/// Replaces the Phase 1 static mock list with a real, paginated feed backed
/// by [CourseRepository] (see `docs/FLUTTER_APP_API_GUIDE.md` §5.12). Unlike
/// News, `q` (search) is a real server-side param here too — see
/// [CoursesFeedNotifier.setSearchQuery].
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_model.dart';
import '../repository/course_repository.dart';

/// The Courses feed's current state: the courses loaded so far for the
/// active category/search filter, pagination position, and loading/error
/// flags.
class CoursesFeedState {
  /// Courses loaded so far, oldest-page-first (i.e. in server order).
  final List<Course> courses;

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

  /// The active `q` search text, or `''` for no search.
  final String searchQuery;

  /// Constructs a [CoursesFeedState].
  const CoursesFeedState({
    this.courses = const [],
    this.currentPage = 0,
    this.hasNextPage = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.selectedCategoryId,
    this.searchQuery = '',
  });

  /// Copies this state, replacing only the fields passed in.
  ///
  /// Pass [clearError]/[clearCategory] `true` to explicitly reset those
  /// fields to `null` (a plain `null` argument otherwise means "keep the
  /// current value", per the usual `copyWith` convention).
  CoursesFeedState copyWith({
    List<Course>? courses,
    int? currentPage,
    bool? hasNextPage,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
    int? selectedCategoryId,
    bool clearCategory = false,
    String? searchQuery,
  }) {
    return CoursesFeedState(
      courses: courses ?? this.courses,
      currentPage: currentPage ?? this.currentPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

/// [StateNotifier] managing [CoursesFeedState] — the Courses screen watches
/// this instead of calling [CourseRepository] directly.
class CoursesFeedNotifier extends StateNotifier<CoursesFeedState> {
  final CourseRepository _repository;
  final Ref _ref;
  Timer? _debounce;

  /// Constructs a [CoursesFeedNotifier] and immediately loads page 1.
  CoursesFeedNotifier(this._repository, this._ref)
      : super(const CoursesFeedState()) {
    loadInitial();
  }

  /// Fetches page 1 for the current filters, replacing the feed. Called
  /// once when the provider is first created.
  Future<void> loadInitial() => _fetchFirstPage(showLoading: true);

  /// Re-fetches page 1 for the current filters (pull-to-refresh).
  Future<void> refresh() => _fetchFirstPage(showLoading: false);

  /// Locally patches [courseId]'s `hasAccess` within the already-fetched
  /// feed, if present — called by `CourseDetailNotifier.mockPurchase()` so
  /// the Explore/Purchased split reflects a purchase immediately without
  /// needing a full feed re-fetch.
  void patchCourseAccess(int courseId, bool hasAccess) {
    state = state.copyWith(courses: [
      for (final course in state.courses)
        if (course.id == courseId)
          course.copyWith(hasAccess: hasAccess)
        else
          course,
    ]);
  }

  /// Switches the active category filter and re-fetches page 1 — category
  /// filtering is always a fresh network call, never a client-side filter.
  Future<void> selectCategory(int? categoryId) async {
    state = state.copyWith(
      selectedCategoryId: categoryId,
      clearCategory: categoryId == null,
    );
    await _fetchFirstPage(showLoading: true);
  }

  /// Updates the search text and, after a 400ms pause in typing, re-fetches
  /// page 1 with `?q=`.
  ///
  /// Debounced because — unlike News, which has no search endpoint and
  /// filters client-side — Courses' search really is a server round trip
  /// (§5.12), so firing one request per keystroke would hammer the backend.
  void setSearchQuery(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: query);
      _fetchFirstPage(showLoading: true);
    });
  }

  /// Fetches the next page and appends it to [CoursesFeedState.courses].
  ///
  /// A no-op while a load is already in flight or once [hasNextPage] is
  /// false — safe to call repeatedly from a scroll listener.
  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasNextPage) return;
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final page = await _repository.fetchCourses(
        categoryId: state.selectedCategoryId,
        q: state.searchQuery,
        page: state.currentPage + 1,
        token: token,
      );
      state = state.copyWith(
        courses: [...state.courses, ...page.courses],
        currentPage: page.currentPage,
        hasNextPage: page.hasNextPage,
        isLoadingMore: false,
      );
    } on ApiException catch (e) {
      await _handleError(e);
      state = state.copyWith(isLoadingMore: false);
    } catch (_) {
      // A malformed course in the response (e.g. an admin-created course
      // missing a "required" field) must not leave isLoadingMore stuck
      // true forever — surface a retryable error instead of hanging.
      state = state.copyWith(
        isLoadingMore: false,
        error: 'Something went wrong loading more courses.',
      );
    }
  }

  /// Background refresh used by auto-refresh: re-fetches page 1 without a
  /// spinner or error, and keeps the current list if it fails.
  ///
  /// Skipped once the user has scrolled into later pages (replacing the list
  /// with page 1 would yank them back to the top) or while another load runs.
  Future<void> refreshSilently() async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;
    if (state.isLoading || state.isLoadingMore || state.currentPage > 1) return;
    try {
      final page = await _repository.fetchCourses(
        categoryId: state.selectedCategoryId,
        q: state.searchQuery,
        page: 1,
        token: token,
      );
      if (!mounted) return;
      // Ignore the result if the user changed filter/search meanwhile.
      if (state.isLoading || state.isLoadingMore || state.currentPage > 1) {
        return;
      }
      state = state.copyWith(
        courses: page.courses,
        currentPage: page.currentPage,
        hasNextPage: page.hasNextPage,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
      }
    } catch (_) {
      // Ignored: keep showing the last good data.
    }
  }

  /// Shared implementation for [loadInitial]/[refresh]/[selectCategory]/
  /// [setSearchQuery] — all fetch page 1 and replace the current list.
  Future<void> _fetchFirstPage({required bool showLoading}) async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoading: showLoading, clearError: true);
    try {
      final page = await _repository.fetchCourses(
        categoryId: state.selectedCategoryId,
        q: state.searchQuery,
        page: 1,
        token: token,
      );
      state = state.copyWith(
        courses: page.courses,
        currentPage: page.currentPage,
        hasNextPage: page.hasNextPage,
        isLoading: false,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      // Unlike loadMore's failure (which keeps the already-good current
      // page and just flags the error), a first-page failure must clear
      // [courses] too — otherwise a filter switch that fails silently
      // leaves the *previous* filter's results on screen with no error
      // shown, which reads as "this is the answer for the new filter".
      state =
          state.copyWith(isLoading: false, courses: const [], error: e.message);
    } catch (_) {
      // Same reasoning — a parsing crash on one bad course (e.g. an
      // admin-created course missing a "required" field) must not leave
      // [isLoading] stuck true (an endless spinner) or silently keep
      // showing a stale, previously-fetched course list.
      state = state.copyWith(
        isLoading: false,
        courses: const [],
        error: 'Something went wrong loading courses.',
      );
    }
  }

  /// Shared 401 handling for [loadMore] specifically (a page-append
  /// failure keeps the already-good current list, unlike [_fetchFirstPage],
  /// which has its own inline handling so it can also clear [courses] on
  /// a non-401 failure). A `401` uses the app's existing "session expired,
  /// please log back in" flow; any other error is surfaced inline via
  /// [CoursesFeedState.error].
  Future<void> _handleError(ApiException error) async {
    if (error.statusCode == 401) {
      await _ref.read(authProvider.notifier).logout();
      return;
    }
    state = state.copyWith(error: error.message);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

/// Provider exposing the Courses feed's [CoursesFeedState] and
/// [CoursesFeedNotifier].
final coursesFeedProvider =
    StateNotifierProvider<CoursesFeedNotifier, CoursesFeedState>((ref) {
  return CoursesFeedNotifier(ref.watch(courseRepositoryProvider), ref);
});

/// Courses available to purchase — excludes anything the user already has
/// access to. Derived client-side over whatever page(s) of
/// [coursesFeedProvider] have been fetched so far, since `GET /courses` has
/// no server-side `has_access` filter to ask for instead. Known limitation:
/// the Purchased tab's infinite-scroll walks the same underlying pages as
/// Explore, so it may fetch several mostly-Explore pages before surfacing
/// more purchased courses.
final exploreCoursesProvider = Provider<List<Course>>((ref) {
  return ref
      .watch(coursesFeedProvider)
      .courses
      .where((course) => !course.hasAccess)
      .toList();
});

/// Courses the user already has access to — see [exploreCoursesProvider]'s
/// doc comment for the shared derivation and its known limitation.
final purchasedCoursesProvider = Provider<List<Course>>((ref) {
  return ref
      .watch(coursesFeedProvider)
      .courses
      .where((course) => course.hasAccess)
      .toList();
});
