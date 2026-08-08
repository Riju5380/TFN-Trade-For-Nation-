/// Riverpod providers for Courses search and dynamic category filtering.
///
/// Mirrors the News feature's `news_filter_provider.dart` pattern: manages
/// client-side filter state and derives filtered course lists + dynamic
/// category chips from [coursesProvider].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/course_model.dart';
import 'courses_provider.dart';

/// Immutable state holding active filter criteria for the Courses screen.
class CourseFilterState {
  /// Active text query used to filter courses by title and instructor.
  final String searchQuery;

  /// Selected topic category filter, or `null` when displaying "All" categories.
  final String? selectedCategory;

  /// Constructs a [CourseFilterState] instance.
  const CourseFilterState({
    this.searchQuery = '',
    this.selectedCategory,
  });

  /// Creates a copy of this state with updated parameters.
  ///
  /// Pass [clearCategory] = true to explicitly reset [selectedCategory] to `null`.
  CourseFilterState copyWith({
    String? searchQuery,
    String? selectedCategory,
    bool clearCategory = false,
  }) {
    return CourseFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
    );
  }
}

/// [StateNotifier] managing the [CourseFilterState] for the Courses screen.
class CourseFilterNotifier extends StateNotifier<CourseFilterState> {
  /// Constructs a [CourseFilterNotifier] initialized with default filter state.
  CourseFilterNotifier() : super(const CourseFilterState());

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

/// Provider managing [CourseFilterState] for search and category chip filtering.
///
/// Shared across both Courses sub-tabs, so searching/filtering on one tab
/// carries over to the other.
final courseFilterProvider =
    StateNotifierProvider<CourseFilterNotifier, CourseFilterState>((ref) {
  return CourseFilterNotifier();
});

/// Derived provider computing the distinct set of categories present in the full catalog.
///
/// Dynamically extracts non-duplicate categories from [coursesProvider] and
/// sorts them alphabetically, matching how News derives its category chips.
final courseCategoriesProvider = Provider<List<String>>((ref) {
  final courses = ref.watch(coursesProvider);
  final categories = courses.map((course) => course.category).toSet().toList()
    ..sort();
  return categories;
});

/// Applies [CourseFilterState] to a list of courses: category exact-match
/// plus a case-insensitive substring match against title and instructor.
List<Course> _applyFilter(List<Course> courses, CourseFilterState filter) {
  final query = filter.searchQuery.trim().toLowerCase();

  return courses.where((course) {
    final matchesCategory = filter.selectedCategory == null ||
        course.category == filter.selectedCategory;
    final matchesSearch = query.isEmpty ||
        course.title.toLowerCase().contains(query) ||
        course.instructor.toLowerCase().contains(query);
    return matchesCategory && matchesSearch;
  }).toList();
}

/// Explore Courses, filtered by the current search query and category.
final filteredExploreCoursesProvider = Provider<List<Course>>((ref) {
  final courses = ref.watch(exploreCoursesProvider);
  final filter = ref.watch(courseFilterProvider);
  return _applyFilter(courses, filter);
});

/// Purchased Courses, filtered by the current search query and category.
final filteredPurchasedCoursesProvider = Provider<List<Course>>((ref) {
  final courses = ref.watch(purchasedCoursesProvider);
  final filter = ref.watch(courseFilterProvider);
  return _applyFilter(courses, filter);
});
