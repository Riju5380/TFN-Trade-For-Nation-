/// Riverpod providers for News feature search and dynamic category filtering.
///
/// Manages client-side filter state ([NewsFilterState]) and derives filtered
/// news lists and dynamic category collections from [newsListProvider].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/news_model.dart';
import 'news_provider.dart';

/// Immutable state holding active filter criteria for the News screen.
class NewsFilterState {
  /// Active text query used to filter news by title and description.
  final String searchQuery;

  /// Selected topic category filter, or `null` when displaying "All" categories.
  final String? selectedCategory;

  /// Constructs a [NewsFilterState] instance.
  const NewsFilterState({
    this.searchQuery = '',
    this.selectedCategory,
  });

  /// Creates a copy of this state with updated parameters.
  ///
  /// Pass [clearCategory] = true to explicitly reset [selectedCategory] to `null`.
  NewsFilterState copyWith({
    String? searchQuery,
    String? selectedCategory,
    bool clearCategory = false,
  }) {
    return NewsFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
    );
  }
}

/// [StateNotifier] managing the [NewsFilterState] for the News screen.
///
/// Provides methods to update search text and toggle category selection.
class NewsFilterNotifier extends StateNotifier<NewsFilterState> {
  /// Constructs a [NewsFilterNotifier] initialized with default filter state.
  NewsFilterNotifier() : super(const NewsFilterState());

  /// Updates the active search query text.
  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  /// Toggles or updates the selected category filter.
  ///
  /// If the requested [category] is already selected or `null`, resets selection to "All" (`null`).
  void selectCategory(String? category) {
    if (state.selectedCategory == category || category == null) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(selectedCategory: category);
    }
  }

  /// Resets the search query to an empty string.
  void clearSearch() {
    state = state.copyWith(searchQuery: '');
  }
}

/// Provider managing [NewsFilterState] for search and category chip filtering.
final newsFilterProvider =
    StateNotifierProvider<NewsFilterNotifier, NewsFilterState>((ref) {
  return NewsFilterNotifier();
});

/// Derived provider computing the distinct set of categories present in current news list.
///
/// Dynamically extracts non-duplicate topic categories from [newsListProvider]
/// and sorts them alphabetically. This simulates runtime API category derivation.
final newsCategoriesProvider = Provider<List<String>>((ref) {
  final newsList = ref.watch(newsListProvider);
  final categoriesSet = newsList.map((item) => item.category).toSet();
  final categories = categoriesSet.toList()..sort();
  return categories;
});

/// Derived provider filtering [newsListProvider] according to [newsFilterProvider] criteria.
///
/// Filters articles by category (exact match) and search query (case-insensitive
/// substring match against headline [News.title] and body [News.description]).
final filteredNewsProvider = Provider<List<News>>((ref) {
  final newsList = ref.watch(newsListProvider);
  final filterState = ref.watch(newsFilterProvider);

  final query = filterState.searchQuery.trim().toLowerCase();

  return newsList.where((item) {
    // Check category match
    final matchesCategory = filterState.selectedCategory == null ||
        item.category == filterState.selectedCategory;

    // Check search query match (case-insensitive substring match in title & description)
    final matchesSearch = query.isEmpty ||
        item.title.toLowerCase().contains(query) ||
        item.description.toLowerCase().contains(query);

    return matchesCategory && matchesSearch;
  }).toList();
});
