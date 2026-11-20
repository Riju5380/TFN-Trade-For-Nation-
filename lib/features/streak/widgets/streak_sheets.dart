import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/study_provider.dart';
import '../study_logic.dart';

/// The weekly goal choices, in minutes: 1h, 2h, 3h, 5h, 7h, 10h.
const List<int> kWeeklyGoalChoices = [60, 120, 180, 300, 420, 600];

/// Opens the "How your streak works" bottom sheet for a streak of
/// [streak] days. Shown over the floating nav bar (root navigator).
Future<void> showStreakExplainer(BuildContext context, int streak) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _StreakExplainerSheet(streak: streak),
  );
}

/// Opens the "Weekly goal" picker bottom sheet, saving the choice straight
/// to the study notifier.
Future<void> showWeeklyGoalSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) => const _WeeklyGoalSheet(),
  );
}

/// Contents of the "How your streak works" sheet.
class _StreakExplainerSheet extends StatelessWidget {
  final int streak;

  const _StreakExplainerSheet({required this.streak});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_fire_department_rounded,
                    size: 30, color: scheme.secondary),
                const SizedBox(width: 12),
                Text('How your streak works',
                    style: theme.textTheme.headlineSmall),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              streak == 1
                  ? 'Your streak is 1 day in a row.'
                  : 'Your streak is $streak days in a row.',
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 22),
            const _Rule(
              icon: Icons.play_circle_outline_rounded,
              title: 'What counts as a study day',
              body: 'Studying for at least 1 minute in a day: watching a '
                  'lesson video or reading a lesson document. Time counts '
                  'only while a video is playing or a document is open on '
                  'your screen.',
            ),
            const _Rule(
              icon: Icons.add_circle_outline_rounded,
              title: 'How it grows',
              body: 'Study again the next day and the streak goes up by one. '
                  'If you have not studied yet today, your streak stays safe '
                  'until midnight.',
            ),
            const _Rule(
              icon: Icons.refresh_rounded,
              title: 'When it resets',
              body: 'Miss a whole day and the streak starts again from 0.',
            ),
            const _Rule(
              icon: Icons.flag_outlined,
              title: 'Weekly goal',
              body: 'The bar adds up your study time from Monday to Sunday '
                  'and compares it with your goal. It starts fresh every '
                  'Monday.',
            ),
            const SizedBox(height: 4),
            Text(
              'Study time and streaks are saved on this phone only.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One explanation row (icon tile + bold title + body text) in the
/// explainer sheet.
class _Rule extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _Rule({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 24, color: scheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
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

/// Contents of the "Weekly goal" picker sheet.
class _WeeklyGoalSheet extends ConsumerWidget {
  const _WeeklyGoalSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selected = ref.watch(studySummaryProvider).goalMinutes;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Weekly goal', style: theme.textTheme.headlineSmall),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'How long would you like to study each week?',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final minutes in kWeeklyGoalChoices)
              ListTile(
                title: Text(formatMinutes(minutes),
                    style: theme.textTheme.bodyLarge),
                trailing: minutes == selected
                    ? Icon(Icons.check_rounded,
                        color: theme.colorScheme.primary)
                    : null,
                onTap: () {
                  ref
                      .read(studyProvider.notifier)
                      .setWeeklyGoalMinutes(minutes);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}
