import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../courses/models/study_activity_model.dart';
import '../../courses/providers/study_activity_provider.dart';
import '../providers/weekly_goal_provider.dart';

/// Monday of the calendar week that contains [now], at midnight.
DateTime startOfWeek(DateTime now) =>
    DateTime(now.year, now.month, now.day - (now.weekday - 1));

/// Time left until the end of today, as `6h 12m` or `45 min`.
String timeLeftToday(DateTime now) {
  final midnight = DateTime(now.year, now.month, now.day + 1);
  final minutes = midnight.difference(now).inMinutes;
  return formatMinutes(minutes < 1 ? 1 : minutes);
}

/// A compact card for the student's study streak and weekly goal: a flame,
/// the streak length, how long is left to reach this week's goal, a thin
/// progress bar, and — while today's study is still needed to keep the
/// streak — a live "time left today" countdown chip.
///
/// Tapping it lets the student change the weekly goal. Study time, streaks
/// and the goal live on this phone only (the backend has none of them).
class WeekStreakCard extends ConsumerWidget {
  /// Constructs a [WeekStreakCard].
  const WeekStreakCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final activity = ref.watch(studyActivityProvider);
    final goalMinutes = ref.watch(weeklyGoalProvider);
    final now = DateTime.now();

    // Minutes studied this calendar week (Monday up to today).
    final monday = startOfWeek(now);
    var totalMinutes = 0;
    for (var i = 0; i < 7; i++) {
      totalMinutes += activity
              .secondsOn(DateTime(monday.year, monday.month, monday.day + i)) ~/
          60;
    }
    final goalReached = totalMinutes >= goalMinutes;
    final fraction = (totalMinutes / goalMinutes).clamp(0.0, 1.0);

    final streak = activity.streak(now);
    final studiedToday =
        activity.secondsOn(now) >= StudyActivity.streakThresholdSeconds;
    final atRisk = streak > 0 && !studiedToday;

    final String title =
        streak > 0 ? '$streak day streak' : 'Start your streak';
    final String subtitle = goalReached
        ? 'Weekly goal reached'
        : streak == 0 && totalMinutes == 0
            ? 'Study for 1 minute to begin'
            : '${formatMinutes(goalMinutes - totalMinutes)} left this week';

    // Flame tile colours: saffron while at risk, green once studied, grey
    // before the first day.
    final Color tileBackground;
    final Color tileForeground;
    if (streak == 0) {
      tileBackground = colors.primaryContainer;
      tileForeground = colors.onSurfaceVariant;
    } else if (atRisk) {
      tileBackground = colors.secondaryContainer;
      tileForeground = colors.secondary;
    } else {
      tileBackground = colors.primaryContainer;
      tileForeground = colors.primary;
    }

    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          children: [
            Row(
              children: [
                // Tapping the flame explains how the streak works.
                Tooltip(
                  message: 'How your streak works',
                  child: Material(
                    color: tileBackground,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => showStreakInfo(context, streak: streak),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.local_fire_department_rounded,
                            size: 24, color: tileForeground),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (atRisk)
                  _Countdown(
                    builder: (left) => _Chip(
                      text: '$left left today',
                      background: colors.secondaryContainer,
                      foreground: colors.secondary,
                    ),
                  )
                else if (streak > 0)
                  _Chip(
                    text: 'Studied today',
                    background: colors.primaryContainer,
                    foreground: colors.primary,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 6,
                color: goalReached ? colors.tertiary : colors.primary,
                backgroundColor: colors.outlineVariant,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${formatMinutes(totalMinutes)} this week',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
                // The chosen weekly goal, tappable to change it.
                InkWell(
                  onTap: () => _pickGoal(context, ref, goalMinutes),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Goal ${formatMinutes(goalMinutes)}',
                          style: theme.textTheme.labelLarge
                              ?.copyWith(color: colors.primary),
                        ),
                        const SizedBox(width: 5),
                        Icon(Icons.edit_outlined,
                            size: 14, color: colors.primary),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Lets the student pick a new weekly goal.
  Future<void> _pickGoal(BuildContext context, WidgetRef ref, int current) {
    return showModalBottomSheet<void>(
      context: context,
      // Opens above the whole shell, so the floating bottom bar cannot cover it.
      useRootNavigator: true,
      showDragHandle: true,
      // Scrollable so the six choices still fit on a small screen.
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Weekly goal',
                  style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'How long would you like to study each week?',
                style: Theme.of(sheetContext).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(sheetContext).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              for (final minutes in weeklyGoalChoices)
                ListTile(
                  title: Text(formatMinutes(minutes)),
                  trailing: minutes == current
                      ? Icon(Icons.check_rounded,
                          color: Theme.of(sheetContext).colorScheme.primary)
                      : null,
                  onTap: () {
                    ref.read(weeklyGoalProvider.notifier).setGoal(minutes);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a small sheet that explains what the streak (the flame count) means
/// and exactly how it is measured. [streak] is the student's current count.
Future<void> showStreakInfo(BuildContext context, {required int streak}) {
  return showModalBottomSheet<void>(
    context: context,
    // Opens above the whole shell, so the floating bottom bar cannot cover it.
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final colors = theme.colorScheme;

      Widget point(IconData icon, String title, String body) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 19, color: colors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        body,
                        style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.45, color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.local_fire_department_rounded,
                      color: colors.secondary, size: 26),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('How your streak works',
                        style: theme.textTheme.titleLarge),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                streak == 0
                    ? 'You have no streak yet. Study today to start one.'
                    : 'Your streak is $streak ${streak == 1 ? 'day' : 'days'} '
                        'in a row.',
                style:
                    theme.textTheme.bodyLarge?.copyWith(color: colors.primary),
              ),
              const SizedBox(height: 18),
              point(
                Icons.play_circle_outline_rounded,
                'What counts as a study day',
                'Studying for at least 1 minute in a day: watching a lesson '
                    'video or reading a lesson document. Time counts only '
                    'while a video is playing or a document is open on your '
                    'screen.',
              ),
              point(
                Icons.add_circle_outline_rounded,
                'How it grows',
                'Study again the next day and the streak goes up by one. If '
                    'you have not studied yet today, your streak stays safe '
                    'until midnight.',
              ),
              point(
                Icons.restart_alt_rounded,
                'When it resets',
                'Miss a whole day and the streak starts again from 0.',
              ),
              point(
                Icons.flag_outlined,
                'Weekly goal',
                'The bar adds up your study time from Monday to Sunday and '
                    'compares it with your goal. It starts fresh every '
                    'Monday.',
              ),
              Text(
                'Study time and streaks are saved on this phone only.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}

/// A small rounded status chip on the right of the streak card.
class _Chip extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const _Chip({
    required this.text,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
      ),
    );
  }
}

/// Rebuilds [builder] every minute with the time left today, so the
/// countdown on Home stays current without the student doing anything.
class _Countdown extends StatefulWidget {
  final Widget Function(String left) builder;

  const _Countdown({required this.builder});

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(timeLeftToday(DateTime.now()));
}
