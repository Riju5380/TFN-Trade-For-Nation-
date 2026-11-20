import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/providers/auth_provider.dart';
import '../../courses/providers/courses_provider.dart';
import '../../live_calls/providers/live_calls_provider.dart';
import '../../trading/providers/market_tab_provider.dart';
import '../widgets/quick_action_block.dart';

/// Quick-action launcher screen for the Home tab (Bottom nav tab index 0).
///
/// Serves as a pure launcher providing direct access cards to key app
/// features, laid out per the Stitch "home_launcher" mockup: a personal
/// greeting, a featured Virtual Trading banner, a full-width Courses row,
/// a two-column Live Calls/News row, a half-width IPOs card, a full-width
/// Community Chat row, and a half-width Certifications card.
class HomeScreen extends ConsumerStatefulWidget {
  /// Constructs a [HomeScreen] quick-action launcher widget.
  const HomeScreen({super.key});

  /// Uniform gap used between every card/row on this screen (vertically
  /// between rows and horizontally between the two cards in a row), so
  /// spacing reads as one consistent grid rather than a mix of sizes. Cards
  /// are sized to their own content (no fixed heights) so this gap is the
  /// *only* space between cards — no leftover dead space inside a card can
  /// make one gap look bigger than another.
  static const double _gap = 10.0;

  /// Returns a time-of-day greeting ("Good morning"/afternoon/evening/night)
  /// for the given [hour] (0-23), per REQUIREMENTS.md's ask for a dynamic
  /// Home greeting instead of a fixed one.
  static String _greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    if (hour < 21) return 'Good evening';
    return 'Good night';
  }

  /// Sub-greeting lines shown under the time-of-day greeting, one per app
  /// pillar (Paper Trading, Courses, News, Community Chat) plus a couple of
  /// generic nudges — picked once per login instead of always showing the
  /// same line (see [_HomeScreenState._subtitle]).
  static const List<String> _subtitles = [
    'Ready to sharpen your strategy today?',
    'Your virtual portfolio is waiting — zero real risk, real experience.',
    'New lessons, new strategies — see what you can learn today.',
    "Catch today's Live Calls before they close.",
    'The markets never sleep — see what moved while you were away.',
    'Practice makes perfect. Place your next virtual trade.',
    "Stay in the loop — check today's market news.",
    'See what other traders are saying in Community Chat.',
    'Every great trader started with practice. Keep going.',
    'Explore Futures, Options, Commodities, and IPOs — risk-free.',
  ];

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Drives the greeting's fade-on-scroll: opacity is derived from
  /// [_scrollController]'s offset (full scroll range needed to fully fade),
  /// so the greeting fades out as the user scrolls up and away from it, and
  /// fades back in on returning to the top.
  final ScrollController _scrollController = ScrollController();

  /// Distance (in pixels) the user must scroll before the greeting is fully
  /// faded out.
  static const double _greetingFadeDistance = 60.0;

  double _greetingOpacity = 1.0;

  /// One of [HomeScreen._subtitles], picked once when this screen is first
  /// built. The Home tab stays alive for the rest of the session (per the
  /// shell's `IndexedStack`), so this only changes again on the next fresh
  /// login — not on every tab switch or rebuild.
  late final String _subtitle =
      HomeScreen._subtitles[Random().nextInt(HomeScreen._subtitles.length)];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateGreetingOpacity);
  }

  void _updateGreetingOpacity() {
    final opacity =
        (1 - _scrollController.offset / _greetingFadeDistance).clamp(0.0, 1.0);
    if (opacity != _greetingOpacity) {
      setState(() => _greetingOpacity = opacity);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Whether the user has any purchased course drives the Courses card
    // subtitle. `GET /courses` (backing purchasedCoursesProvider) never
    // returns per-course progress — only `GET /courses/{id}` does — so this
    // can't show a real "X% Complete" stat without fetching every purchased
    // course's detail just for a home-screen hint; a generic nudge instead.
    final hasPurchasedCourses = ref.watch(purchasedCoursesProvider).isNotEmpty;
    final coursesSubtitle = hasPurchasedCourses
        ? 'Continue where you left off'
        : 'Step-by-step masterclasses';

    // Real logged-in user's name (see auth_provider.dart); falls back to a
    // generic greeting on the off chance this renders before a user loads.
    final displayName = ref.watch(authProvider).user?.name ?? 'Trader';
    final greeting = HomeScreen._greetingForHour(DateTime.now().hour);

    // Watching this here (Home is always mounted once built, per the shell's
    // IndexedStack) is what keeps liveCallsProvider's realtime socket alive
    // for the whole session, not just while the Live Calls screen itself is
    // open — otherwise a badge for a call posted while browsing another tab
    // would be impossible.
    final hasUnseenLiveCall =
        ref.watch(liveCallsProvider.select((s) => s.hasUnseenCall));

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Extra breathing room above the greeting (beyond the scroll
              // view's own padding) so its scroll-fade animation has clean
              // space to play in, instead of feeling cramped against the bar.
              const SizedBox(height: 20),
              Opacity(
                opacity: _greetingOpacity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$greeting, $displayName 👋🏻',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 50),

              // Featured Virtual Trading banner
              SizedBox(
                height: 100,
                width: double.infinity,
                child: QuickActionBlock(
                  label: 'Virtual Trading',
                  subtitle: 'Master the markets with zero risk capital.',
                  icon: Icons.candlestick_chart_rounded,
                  filled: true,
                  onTap: () => context.push('/market'),
                ),
              ),
              const SizedBox(height: HomeScreen._gap),

              // Full-width Courses row
              SizedBox(
                height: 100,
                width: double.infinity,
                child: QuickActionBlock(
                  label: 'Courses',
                  subtitle: coursesSubtitle,
                  icon: Icons.school_rounded,
                  horizontal: true,
                  onTap: () => context.go('/courses'),
                ),
              ),
              const SizedBox(height: HomeScreen._gap),

              // Live Calls / News two-column row
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: QuickActionBlock(
                        label: 'Live Calls',
                        icon: Icons.record_voice_over_rounded,
                        showBadge: hasUnseenLiveCall,
                        onTap: () => context.push('/live-calls'),
                      ),
                    ),
                    const SizedBox(width: HomeScreen._gap),
                    Expanded(
                      child: QuickActionBlock(
                        label: 'News',
                        icon: Icons.newspaper_rounded,
                        onTap: () => context.go('/news'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: HomeScreen._gap),

              // IPOs / Certifications half-width card row
              Row(
                children: [
                  Expanded(
                    child: QuickActionBlock(
                      label: 'IPOs',
                      icon: Icons.rocket_launch_rounded,
                      // Jumps straight to the Market tab's IPOs sub-tab
                      // (REQUIREMENTS.md §2b) instead of a standalone screen.
                      onTap: () {
                        ref.read(marketTabRequestProvider.notifier).state =
                            MarketTab.ipos;
                        context.push('/market');
                      },
                    ),
                  ),
                  const SizedBox(width: HomeScreen._gap),
                  Expanded(
                    child: QuickActionBlock(
                      label: 'Certifications',
                      icon: Icons.workspace_premium_rounded,
                      onTap: () => context.push('/certifications'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: HomeScreen._gap),

              // Full-width Community Chat row
              SizedBox(
                height: 100,
                width: double.infinity,
                child: QuickActionBlock(
                  label: 'Community Chat',
                  subtitle: 'Join the conversation',
                  icon: Icons.forum_rounded,
                  horizontal: true,
                  highlightSubtitle: true,
                  trailingIcon: Icons.chevron_right_rounded,
                  onTap: () => context.go('/community-chat'),
                ),
              ),
              const SizedBox(height: 40),

              // Faded "TFN" brand mark, AngelOne-style — scrollable content,
              // not a fixed overlay, per Srijit's reference screenshot.
              SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    Text(
                      'TFN',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.16),
                      ),
                    ),
                    Text(
                      'Trade For Nation',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.24),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
