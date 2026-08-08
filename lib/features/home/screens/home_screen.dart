import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/providers/auth_provider.dart';
import '../../courses/providers/courses_provider.dart';
import '../../trading/providers/market_tab_provider.dart';
import '../widgets/quick_action_block.dart';

/// Quick-action launcher screen for the Home tab (Bottom nav tab index 0).
///
/// Serves as a pure launcher providing direct access cards to key app
/// features, laid out per the Stitch "home_launcher" mockup: a personal
/// greeting, a featured Virtual Trading banner, a full-width Courses row,
/// a two-column Live Calls/News row, a half-width IPOs card, a full-width
/// Community Chat row, and a half-width Certifications card.
class HomeScreen extends ConsumerWidget {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Real course progress (if any course is in progress) drives the Courses
    // card subtitle instead of a fabricated stat.
    final purchasedCourses = ref.watch(purchasedCoursesProvider);
    final inProgress = purchasedCourses.where((c) => !c.isCompleted).toList();
    final coursesSubtitle = inProgress.isNotEmpty
        ? '${inProgress.first.progressPercent.round()}% Complete'
        : 'Step-by-step masterclasses';

    // Real logged-in user's name (see auth_provider.dart); falls back to a
    // generic greeting on the off chance this renders before a user loads.
    final displayName = ref.watch(authProvider).user?.name ?? 'Trader';
    final greeting = _greetingForHour(DateTime.now().hour);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $displayName 👋🏻',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Ready to sharpen your strategy today?',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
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
                  onTap: () => context.go('/market'),
                ),
              ),
              const SizedBox(height: _gap),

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
              const SizedBox(height: _gap),

              // Live Calls / News two-column row
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: QuickActionBlock(
                        label: 'Live Calls',
                        icon: Icons.record_voice_over_rounded,
                        onTap: () => context.push('/live-calls'),
                      ),
                    ),
                    const SizedBox(width: _gap),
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
              const SizedBox(height: _gap),

              // IPOs half-width card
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
                        context.go('/market');
                      },
                    ),
                  ),
                  const SizedBox(width: _gap),
                  const Expanded(child: SizedBox()),
                ],
              ),
              const SizedBox(height: _gap),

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
              const SizedBox(height: _gap),

              // Certifications half-width card
              Row(
                children: [
                  Expanded(
                    child: QuickActionBlock(
                      label: 'Certifications',
                      icon: Icons.workspace_premium_rounded,
                      onTap: () => context.push('/certifications'),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  const Expanded(child: SizedBox()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
