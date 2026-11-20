/// Courses tab screen (Bottom nav tab index 2).
///
/// Two views per REQUIREMENTS.md §6, chosen with an Explore | Purchased
/// toggle: Explore (browse/purchase) and Purchased (continue learning). No own
/// AppBar — the shell's DynamicTopBar already renders above this. Search is a
/// real server-side call (`GET /courses?q=`, debounced — see
/// `CoursesFeedNotifier.setSearchQuery`), unlike News' client-side-only
/// search over already-loaded articles.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../../../core/widgets/tfn_search_field.dart';
import '../../../core/widgets/tfn_segmented_toggle.dart';
import '../models/course_model.dart';
import '../providers/courses_provider.dart';
import '../widgets/course_card.dart';
import '../widgets/course_category_chips.dart';

/// The Courses tab: search bar, category chips, the Explore | Purchased
/// toggle and the matching course list, all in one scrollable so the whole
/// page scrolls as a single motion.
///
/// Explore and Purchased both read from the same underlying
/// [coursesFeedProvider] fetch (there's no server-side `has_access` filter
/// to fetch each independently — see [exploreCoursesProvider]'s doc
/// comment), so scrolling either view calls the same shared
/// [CoursesFeedNotifier.loadMore]/`refresh`.
class CoursesScreen extends ConsumerStatefulWidget {
  /// Constructs a [CoursesScreen] widget.
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;

  /// 0 = Explore, 1 = Purchased.
  int _view = 0;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Requests the next page once the user scrolls within 200px of the
  /// bottom. [CoursesFeedNotifier.loadMore] is itself a no-op while a fetch
  /// is already in flight or once there's no next page.
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(coursesFeedProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(coursesFeedProvider);
    final explore = ref.watch(exploreCoursesProvider);
    final purchased = ref.watch(purchasedCoursesProvider);
    final courses = _view == 0 ? explore : purchased;

    // Keep controller text in sync with provider state if cleared
    // externally.
    if (_searchController.text != feedState.searchQuery) {
      _searchController.value = TextEditingValue(
        text: feedState.searchQuery,
        selection:
            TextSelection.collapsed(offset: feedState.searchQuery.length),
      );
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(coursesFeedProvider.notifier).refresh(),
        child: CustomScrollView(
          controller: _scrollController,
          // Keeps pull-to-refresh reachable even when the list is shorter
          // than the viewport (loading/error/empty states).
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                    child: TfnSearchField(
                      controller: _searchController,
                      hint: 'Search courses',
                      onChanged: (query) => ref
                          .read(coursesFeedProvider.notifier)
                          .setSearchQuery(query),
                      onCleared: () => ref
                          .read(coursesFeedProvider.notifier)
                          .setSearchQuery(''),
                    ),
                  ),
                  const CourseCategoryChips(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                    child: TfnSegmentedToggle(
                      labels: const ['Explore', 'Purchased'],
                      counts: [null, purchased.length],
                      selectedIndex: _view,
                      onChanged: (index) => setState(() => _view = index),
                    ),
                  ),
                ],
              ),
            ),
            ..._buildListSlivers(context, feedState, courses),
          ],
        ),
      ),
    );
  }

  /// Builds the list body's sliver(s): a spinner on first load, an inline
  /// error with a retry button if the initial load failed, an empty-state
  /// message, or the course list with an infinite-scroll footer loader.
  List<Widget> _buildListSlivers(
    BuildContext context,
    CoursesFeedState feedState,
    List<Course> courses,
  ) {
    if (feedState.isLoading && feedState.courses.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    if (feedState.error != null && feedState.courses.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: TfnEmptyState(
            icon: Icons.cloud_off_rounded,
            title: "Couldn't load courses",
            message: feedState.error!,
            actionLabel: 'Retry',
            onAction: () =>
                ref.read(coursesFeedProvider.notifier).loadInitial(),
          ),
        ),
      ];
    }

    if (courses.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: TfnEmptyState(
            icon: _view == 0
                ? Icons.check_circle_outline_rounded
                : Icons.menu_book_outlined,
            title: _view == 0 ? 'All caught up' : 'No courses yet',
            message: _view == 0
                ? "You've purchased every available course!"
                : 'No purchased courses yet — explore courses to get started.',
            actionLabel: _view == 0 ? null : 'Explore courses',
            onAction: _view == 0 ? null : () => setState(() => _view = 0),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        // Bottom padding keeps the last card clear of the floating nav bar.
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index >= courses.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.0),
                  child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2.0)),
                );
              }
              final course = courses[index];
              return CourseCard(
                course: course,
                onTap: () => context.push('/courses/${course.id}'),
              );
            },
            childCount: courses.length + (feedState.isLoadingMore ? 1 : 0),
          ),
        ),
      ),
    ];
  }
}
