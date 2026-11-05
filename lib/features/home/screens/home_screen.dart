import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../courses/providers/study_activity_provider.dart';
import '../widgets/continue_learning_card.dart';
import '../widgets/home_courses_for_you.dart';
import '../widgets/home_latest_news.dart';
import '../widgets/home_quick_actions.dart';
import '../widgets/week_streak_card.dart';

/// The Home tab (bottom nav index 0).
///
/// From top to bottom: a greeting with the student's streak, a slim
/// "continue learning" card, "Courses for you" (the main route to a
/// purchase), the compact streak and weekly-goal card, four quick-action
/// cards, the latest news, and a faint TFN brand mark.
class HomeScreen extends ConsumerWidget {
  /// Constructs a [HomeScreen].
  const HomeScreen({super.key});

  /// "Good morning" / "Good afternoon" / "Good evening" / "Good night" for
  /// the given [hour] (0-23).
  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    if (hour < 21) return 'Good evening';
    return 'Good night';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // First name only — the full name is on the Profile page.
    final fullName = ref.watch(authProvider).user?.name ?? 'Trader';
    final firstName = fullName.trim().split(RegExp(r'\s+')).first;
    final now = DateTime.now();
    final streak = ref.watch(studyActivityProvider).streak(now);
    final studiedToday = ref.watch(studyActivityProvider).secondsOn(now) >= 60;
    // A streak that still needs today's study is shown in saffron.
    final atRisk = streak > 0 && !studiedToday;

    return Scaffold(
      body: SafeArea(
        // The floating bottom bar sits over the page, so only the top is kept
        // clear here and the bar's height is added as scroll padding below.
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 16, 20, 16 + MediaQuery.paddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greetingForHour(now.hour),
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        Text(
                          firstName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineMedium
                              ?.copyWith(fontSize: 30),
                        ),
                      ],
                    ),
                  ),
                  _StreakPill(streak: streak, atRisk: atRisk),
                ],
              ),
              const SizedBox(height: 20),
              // Returning students see where to pick up (nothing for new ones).
              const ContinueLearningCard(),
              const SizedBox(height: 20),
              // The main route to a purchase, so it leads the page.
              const HomeCoursesForYou(),
              const SizedBox(height: 20),
              const WeekStreakCard(),
              const SizedBox(height: 20),
              const HomeQuickActions(),
              const SizedBox(height: 20),
              const HomeLatestNews(),
              const SizedBox(height: 12),
              // Faint brand mark, as on the previous Home.
              Column(
                children: [
                  Text(
                    'TFN',
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.onSurface.withValues(alpha: 0.14),
                    ),
                  ),
                  Text(
                    'Trade For Nation',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// The flame and day count in the greeting row: saffron when the streak
/// still needs today's study, green otherwise, grey at zero.
class _StreakPill extends StatelessWidget {
  final int streak;
  final bool atRisk;

  const _StreakPill({required this.streak, required this.atRisk});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final Color background;
    final Color foreground;
    if (streak == 0) {
      background = colors.primaryContainer;
      foreground = colors.onSurfaceVariant;
    } else if (atRisk) {
      background = colors.secondaryContainer;
      foreground = colors.secondary;
    } else {
      background = colors.primaryContainer;
      foreground = colors.primary;
    }

    return Tooltip(
      message: 'About your streak',
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => showStreakInfo(context, streak: streak),
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.local_fire_department_rounded,
                    size: 18, color: foreground),
                const SizedBox(width: 6),
                Text(
                  '$streak',
                  style: TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
