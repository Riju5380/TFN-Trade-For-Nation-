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
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/auto_refresh.dart';
import 'package:go_router/go_router.dart';
import '../models/course_model.dart';
import '../providers/courses_provider.dart';
import '../widgets/course_card.dart';
import '../widgets/course_category_chips.dart';
import '../widgets/course_tab_switch.dart';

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
    return AutoRefresh(
        onRefresh: () =>
            ref.read(coursesFeedProvider.notifier).refreshSilently(),
        child: DefaultTabController(
          length: 2,
          child: Scaffold(
            // The search box and categories scroll away as you read down the
            // list; the Explore/Purchased switch stays pinned. It lives in the
            // NestedScrollView header, OUTSIDE the swipeable pages, so it
            // never moves while swiping between tabs.
            body: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) => [
                const SliverToBoxAdapter(
                  child: Column(
                    children: [
                      _CoursesSearchBar(),
                      CourseCategoryChips(),
                      SizedBox(height: 12),
                    ],
                  ),
                ),
                // The absorber tells the lists below how much room the pinned
                // switch takes, so their first card is not hidden under it.
                SliverOverlapAbsorber(
                  handle:
                      NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                  sliver: SliverPersistentHeader(
                    pinned: true,
                    delegate: _CoursesSwitchDelegate(
                      backgroundColor:
                          Theme.of(context).scaffoldBackgroundColor,
                      purchasedCount:
                          ref.watch(purchasedCoursesProvider).length,
                    ),
                  ),
                ),
              ],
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
          ),
        ));
  }
}

/// The search box above the tabs. Calls [CoursesFeedNotifier.setSearchQuery],
/// which debounces before firing the real `?q=` network request.
class _CoursesSearchBar extends ConsumerWidget {
  const _CoursesSearchBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(coursesFeedProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 12.0),
      child: AppSearchField(
        hint: 'Search courses',
        query: ref.watch(coursesFeedProvider.select((s) => s.searchQuery)),
        onChanged: notifier.setSearchQuery,
        onClear: () => notifier.setSearchQuery(''),
      ),
    );
  }
}

/// One sub-tab's scrollable list: loading/error/empty states or the course
/// cards, with infinite scroll and pull-to-refresh.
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
  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// Requests the next page once the user scrolls within 200px of the
  /// bottom. [CoursesFeedNotifier.loadMore] is itself a no-op while a fetch
  /// is already in flight or once there's no next page.
  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis == Axis.vertical &&
        n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
      ref.read(coursesFeedProvider.notifier).loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(coursesFeedProvider);
    final courses = ref.watch(widget.coursesProvider);

    return RefreshIndicator(
      onRefresh: () => ref.read(coursesFeedProvider.notifier).refresh(),
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: CustomScrollView(
          // Keeps pull-to-refresh reachable even when the list is shorter
          // than the viewport (loading/error/empty states).
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Keeps the first card clear of the pinned header above.
            SliverOverlapInjector(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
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
        padding: EdgeInsets.fromLTRB(
            20.0, 4.0, 20.0, 20.0 + MediaQuery.paddingOf(context).bottom),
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

/// Pins the Explore/Purchased switch at the top once the search box and
/// chips above it have scrolled away. Opaque [backgroundColor], because list
/// content scrolls underneath it.
class _CoursesSwitchDelegate extends SliverPersistentHeaderDelegate {
  final Color backgroundColor;
  final int purchasedCount;

  /// Constructs a [_CoursesSwitchDelegate].
  _CoursesSwitchDelegate(
      {required this.backgroundColor, required this.purchasedCount});

  /// The switch (50) plus 12 of space below it.
  static const double _height = 62;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      height: _height,
      color: backgroundColor,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      // Align gives the switch loose height, so it keeps its natural size
      // instead of stretching to fill the header.
      child: Align(
        alignment: Alignment.topCenter,
        child: CourseTabSwitch(purchasedCount: purchasedCount),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _CoursesSwitchDelegate oldDelegate) {
    return backgroundColor != oldDelegate.backgroundColor ||
        purchasedCount != oldDelegate.purchasedCount;
  }
}
