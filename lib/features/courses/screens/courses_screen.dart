/// Courses tab screen (Bottom nav tab index 3).
///
/// Two sub-tabs per REQUIREMENTS.md §6: Explore Courses (browse/purchase)
/// and Purchased Courses (progress + certificate). No own AppBar — the
/// shell's DynamicTopBar already renders "Courses" above this. Search bar
/// and dynamic category chips mirror the News tab's filtering pattern (see
/// `news_screen.dart`) and apply to both sub-tabs at once.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/course_model.dart';
import '../providers/courses_filter_provider.dart';
import '../providers/courses_provider.dart';
import '../widgets/course_card.dart';

/// Hosts the search bar, category chips, and Explore Courses / Purchased
/// Courses sub-tabs.
class CoursesScreen extends ConsumerStatefulWidget {
  /// Constructs a [CoursesScreen] widget.
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filterState = ref.watch(courseFilterProvider);
    final categories = ref.watch(courseCategoriesProvider);

    // Keep controller text in sync with provider state if cleared externally
    if (_searchController.text != filterState.searchQuery) {
      _searchController.value = TextEditingValue(
        text: filterState.searchQuery,
        selection:
            TextSelection.collapsed(offset: filterState.searchQuery.length),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: Column(
          children: [
            _buildSearchBar(context, filterState),
            _buildCategoryChipsRow(
                context, categories, filterState.selectedCategory),
            SizedBox(
              height: 36.0,
              child: Material(
                color: Colors.transparent,
                child: TabBar(
                  labelStyle: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                  unselectedLabelStyle: Theme.of(context).textTheme.bodySmall,
                  labelPadding: EdgeInsets.zero,
                  indicatorWeight: 2.0,
                  tabs: const [
                    Tab(text: 'Explore Courses'),
                    Tab(text: 'Purchased Courses'),
                  ],
                ),
              ),
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  _ExploreCoursesList(),
                  _PurchasedCoursesList(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the search [TextField] input bar.
  ///
  /// Filters courses by matching [Course.title] and [Course.instructor] as
  /// the user types.
  Widget _buildSearchBar(BuildContext context, CourseFilterState filterState) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 6.0),
      child: TextField(
        controller: _searchController,
        style: theme.textTheme.bodyMedium,
        onChanged: (query) {
          ref.read(courseFilterProvider.notifier).setSearchQuery(query);
        },
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Search courses by title or instructor...',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: filterState.searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    ref.read(courseFilterProvider.notifier).clearSearch();
                  },
                )
              : null,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14.0, vertical: 4.0),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24.0),
            borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24.0),
            borderSide:
                BorderSide(color: theme.colorScheme.primary, width: 1.5),
          ),
        ),
      ),
    );
  }

  /// Builds a horizontally scrollable row of dynamic category filter chips.
  ///
  /// Includes an "All" chip plus one chip per distinct category in [categories].
  Widget _buildCategoryChipsRow(
      BuildContext context, List<String> categories, String? selectedCategory) {
    return SizedBox(
      height: 28.0,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: _CompactFilterChip(
              label: 'All',
              selected: selectedCategory == null,
              onSelected: () =>
                  ref.read(courseFilterProvider.notifier).selectCategory(null),
            ),
          ),
          for (final category in categories)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: _CompactFilterChip(
                label: category,
                selected: selectedCategory == category,
                onSelected: () => ref
                    .read(courseFilterProvider.notifier)
                    .selectCategory(category),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact category filter chip — slimmer than the default [FilterChip]
/// chrome (tighter padding, shrink-wrapped tap target) so the filter row
/// takes less vertical space above the course list.
class _CompactFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _CompactFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: theme.colorScheme.primaryContainer,
      checkmarkColor: theme.colorScheme.primary,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
    );
  }
}

/// List of courses available to purchase, filtered by search + category.
class _ExploreCoursesList extends ConsumerWidget {
  const _ExploreCoursesList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(filteredExploreCoursesProvider);

    if (courses.isEmpty) {
      final message = ref.watch(exploreCoursesProvider).isEmpty
          ? "You've purchased every available course!"
          : 'No courses match your search or filter.';
      return Center(child: Text(message));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12.0),
      itemCount: courses.length,
      itemBuilder: (context, index) => _buildCard(context, courses[index]),
    );
  }

  Widget _buildCard(BuildContext context, Course course) {
    return CourseCard(
      course: course,
      onTap: () => context.push('/courses/detail', extra: course),
    );
  }
}

/// List of courses the user has purchased, filtered by search + category,
/// with progress shown per card.
class _PurchasedCoursesList extends ConsumerWidget {
  const _PurchasedCoursesList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(filteredPurchasedCoursesProvider);

    if (courses.isEmpty) {
      final message = ref.watch(purchasedCoursesProvider).isEmpty
          ? 'No purchased courses yet — explore courses to get started.'
          : 'No purchased courses match your search or filter.';
      return Center(child: Text(message));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12.0),
      itemCount: courses.length,
      itemBuilder: (context, index) => CourseCard(
        course: courses[index],
        onTap: () => context.push('/courses/detail', extra: courses[index]),
      ),
    );
  }
}
