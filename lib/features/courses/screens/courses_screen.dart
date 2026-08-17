/// Courses tab screen (Bottom nav tab index 3).
///
/// Two sub-tabs per REQUIREMENTS.md §6: Explore Courses (browse/purchase)
/// and Purchased Courses (progress + certificate). No own AppBar — the
/// shell's DynamicTopBar already renders "Courses" above this. Search is a
/// real server-side call (`GET /courses?q=`, debounced — see
/// `CoursesFeedNotifier.setSearchQuery`), unlike News' client-side-only
/// search over already-loaded articles.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/course_model.dart';
import '../providers/courses_provider.dart';
import '../widgets/course_card.dart';
import '../widgets/course_category_chips.dart';

/// Hosts the Explore Courses / Purchased Courses sub-tabs. Each tab renders
/// its own search bar, category chips, pinned tab switcher, and list as one
/// single scrollable (see [_CoursesList]) — so the whole page scrolls as one
/// continuous motion, rather than the search bar/chips/tab bar and the list
/// being two separately-coordinated scroll regions.
class CoursesScreen extends ConsumerWidget {
  /// Constructs a [CoursesScreen] widget.
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: TabBarView(
          children: [
            _CoursesList(
              coursesProvider: exploreCoursesProvider,
              emptyMessage: "You've purchased every available course!",
            ),
            _CoursesList(
              coursesProvider: purchasedCoursesProvider,
              emptyMessage:
                  'No purchased courses yet — explore courses to get started.',
            ),
          ],
        ),
      ),
    );
  }
}

/// One sub-tab's full scrollable content: search bar, category chips, the
/// pinned Explore/Purchased tab switcher, then loading/error/empty states or
/// the course list with infinite scroll and pull-to-refresh — all as slivers
/// in a single [CustomScrollView], so it scrolls as one continuous list
/// instead of a separately-coordinated header + list.
///
/// The [TabBar] here has no explicit `controller` — it picks up the shared
/// one from the ancestor `DefaultTabController` in [CoursesScreen], so both
/// tabs' embedded tab bars always show the same selection.
///
/// Explore and Purchased both read from the same underlying
/// [coursesFeedProvider] fetch (there's no server-side `has_access` filter
/// to fetch each independently — see [exploreCoursesProvider]'s doc
/// comment), so scrolling either tab calls the same shared
/// [CoursesFeedNotifier.loadMore]/`refresh`.
class _CoursesList extends ConsumerStatefulWidget {
  final Provider<List<Course>> coursesProvider;
  final String emptyMessage;

  const _CoursesList(
      {required this.coursesProvider, required this.emptyMessage});

  @override
  ConsumerState<_CoursesList> createState() => _CoursesListState();
}

class _CoursesListState extends ConsumerState<_CoursesList> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;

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
    final courses = ref.watch(widget.coursesProvider);

    // Keep controller text in sync with provider state if cleared
    // externally (e.g. the clear button below).
    if (_searchController.text != feedState.searchQuery) {
      _searchController.value = TextEditingValue(
        text: feedState.searchQuery,
        selection:
            TextSelection.collapsed(offset: feedState.searchQuery.length),
      );
    }

    return RefreshIndicator(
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
                _buildSearchBar(context, feedState),
                const CourseCategoryChips(),
                const SizedBox(height: 6.0),
              ],
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _CoursesTabBarDelegate(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              tabBar: TabBar(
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
          ..._buildListSlivers(context, feedState, courses),
        ],
      ),
    );
  }

  /// Builds the search [TextField] input bar. Calls
  /// [CoursesFeedNotifier.setSearchQuery], which debounces before firing the
  /// real `?q=` network request.
  Widget _buildSearchBar(BuildContext context, CoursesFeedState feedState) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 6.0),
      child: TextField(
        controller: _searchController,
        style: theme.textTheme.bodyMedium,
        onChanged: (query) =>
            ref.read(coursesFeedProvider.notifier).setSearchQuery(query),
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Search courses by title...',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: feedState.searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    ref.read(coursesFeedProvider.notifier).setSearchQuery('');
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
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  feedState.error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 12.0),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(coursesFeedProvider.notifier).loadInitial(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    if (courses.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Text(widget.emptyMessage,
                style: const TextStyle(color: Colors.grey),
                textAlign: TextAlign.center),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.all(12.0),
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

/// Pins the Explore/Purchased [tabBar] at the top once the search bar/chips
/// above it have scrolled away, so switching tabs stays reachable without
/// scrolling back up. Needs an opaque [backgroundColor] since — unlike a
/// scrolled-past sliver — a pinned one keeps sitting above the list content
/// scrolling underneath it.
class _CoursesTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color backgroundColor;

  /// Constructs a [_CoursesTabBarDelegate] pinning [tabBar] over [backgroundColor].
  _CoursesTabBarDelegate({required this.tabBar, required this.backgroundColor});

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      height: minExtent,
      color: backgroundColor,
      child: Material(color: Colors.transparent, child: tabBar),
    );
  }

  @override
  bool shouldRebuild(covariant _CoursesTabBarDelegate oldDelegate) {
    return tabBar != oldDelegate.tabBar ||
        backgroundColor != oldDelegate.backgroundColor;
  }
}
