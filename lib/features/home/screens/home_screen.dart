import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/providers/auth_provider.dart';
import '../../courses/models/course_model.dart';
import '../../courses/providers/courses_provider.dart';
import '../../live_calls/providers/live_calls_provider.dart';
import '../../news/providers/news_provider.dart';
import '../../news/widgets/news_list_tile.dart';
import '../../streak/providers/study_provider.dart';
import '../../streak/widgets/streak_card.dart';
import '../widgets/continue_learning_card.dart';
import '../widgets/featured_course_card.dart';
import '../widgets/home_greeting.dart';
import '../widgets/home_tile.dart';

/// The Home tab (first bottom-nav tab).
///
/// From top to bottom: greeting + streak chip, the "Continue learning" card
/// (once a lesson has been opened), the "Courses for you" carousel, the
/// streak card, four coloured quick tiles (Live calls, Community, My notes,
/// Certificates), "Latest news", and a faint TFN footer mark.
class HomeScreen extends ConsumerWidget {
  /// Constructs the Home screen.
  const HomeScreen({super.key});

  /// Gap between the tile cards, horizontally and vertically.
  static const double _tileGap = 12;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final displayName = ref.watch(authProvider).user?.name ?? 'Trader';
    final summary = ref.watch(studySummaryProvider);

    // Courses worth showing: ones the user can still buy/open, falling back
    // to everything in the feed so the carousel is never needlessly empty.
    final explore = ref.watch(exploreCoursesProvider);
    final allCourses = ref.watch(coursesFeedProvider).courses;
    final List<Course> courses =
        (explore.isNotEmpty ? explore : allCourses).take(8).toList();

    final latestNews = ref.watch(newsFeedProvider).articles.take(3).toList();

    // Watching this here (Home is always mounted once built, per the shell's
    // IndexedStack) is what keeps liveCallsProvider's realtime socket alive
    // for the whole session, not just while the Live Calls screen itself is
    // open — otherwise a badge for a call posted while browsing another tab
    // would be impossible.
    final hasUnseenLiveCall =
        ref.watch(liveCallsProvider.select((s) => s.hasUnseenCall));

    return Scaffold(
      body: ListView(
        // Extra bottom padding so the last item can scroll clear of the
        // floating nav bar.
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 130),
        children: [
          HomeGreeting(fullName: displayName, streak: summary.streak),
          const SizedBox(height: 24),

          if (summary.lastLesson != null) ...[
            ContinueLearningCard(lesson: summary.lastLesson!),
            const SizedBox(height: 28),
          ],

          if (courses.isNotEmpty) ...[
            _SectionHeader(
              title: 'Courses for you',
              onSeeAll: () => context.go('/courses'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 300,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                // Bleed to the screen edges while the first card lines up
                // with the page margin.
                clipBehavior: Clip.none,
                itemCount: courses.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, index) => SizedBox(
                  width: 300,
                  child: FeaturedCourseCard(course: courses[index]),
                ),
              ),
            ),
            const SizedBox(height: 28),
          ],

          const StreakCard(),
          const SizedBox(height: 20),

          // Four quick tiles.
          Row(
            children: [
              Expanded(
                child: HomeTile(
                  title: 'Live calls',
                  subtitle: 'Expert calls',
                  icon: Icons.campaign_rounded,
                  accent: HomeTileColors.liveCalls,
                  showBadge: hasUnseenLiveCall,
                  onTap: () => context.push('/live-calls'),
                ),
              ),
              const SizedBox(width: _tileGap),
              Expanded(
                child: HomeTile(
                  title: 'Community',
                  subtitle: 'Join the chat',
                  icon: Icons.forum_rounded,
                  accent: HomeTileColors.community,
                  onTap: () => context.go('/community-chat'),
                ),
              ),
            ],
          ),
          const SizedBox(height: _tileGap),
          Row(
            children: [
              Expanded(
                child: HomeTile(
                  title: 'My notes',
                  subtitle: 'Your lesson notes',
                  icon: Icons.sticky_note_2_rounded,
                  accent: HomeTileColors.notes,
                  onTap: () => context.push('/my-notes'),
                ),
              ),
              const SizedBox(width: _tileGap),
              Expanded(
                child: HomeTile(
                  title: 'Certificates',
                  subtitle: 'Earned so far',
                  icon: Icons.workspace_premium_rounded,
                  accent: HomeTileColors.certificates,
                  onTap: () => context.push('/certifications'),
                ),
              ),
            ],
          ),

          if (latestNews.isNotEmpty) ...[
            const SizedBox(height: 32),
            _SectionHeader(
              title: 'Latest news',
              onSeeAll: () => context.go('/news'),
            ),
            for (var i = 0; i < latestNews.length; i++) ...[
              NewsListTile(
                news: latestNews[i],
                onTap: () => context.push('/news/detail', extra: latestNews[i]),
              ),
              if (i < latestNews.length - 1)
                Divider(color: scheme.outlineVariant),
            ],
          ],

          // Faint brand mark at the very bottom.
          const SizedBox(height: 36),
          Center(
            child: Column(
              children: [
                Text(
                  'TFN',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface.withValues(alpha: 0.10),
                  ),
                ),
                Text(
                  'Trade For Nation',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.22),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A section title with a green "See all" link on the right.
class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeAll;

  const _SectionHeader({required this.title, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(child: Text(title, style: theme.textTheme.headlineSmall)),
        TextButton(
          onPressed: onSeeAll,
          child: Text(
            'See all',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
