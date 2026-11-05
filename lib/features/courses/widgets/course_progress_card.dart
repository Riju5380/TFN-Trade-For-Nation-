import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/course_model.dart';
import '../utils/lesson_launcher.dart';

/// "Your progress" card on a purchased course: the percentage, a progress
/// bar (gold for premium courses), how many classes are complete, and a big
/// "Continue learning" button that opens the first lesson (video or
/// document) of the first class not yet marked complete.
///
/// The button is hidden when there is nothing to open (every class is
/// complete, or the first unfinished class has no openable lesson yet).
class CourseProgressCard extends ConsumerWidget {
  /// The purchased course.
  final Course course;

  /// Constructs a [CourseProgressCard].
  const CourseProgressCard({super.key, required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final progress = course.courseProgressPercent ?? 0;
    final total = course.modules.length;
    final done = course.modules.where((m) => m.isCompleted).length;
    final next = nextLesson(course);
    final nextModule = course.modules
        .where((m) => !m.isCompleted)
        .cast<CourseModule?>()
        .firstWhere((_) => true, orElse: () => null);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'YOUR PROGRESS',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${progress.toStringAsFixed(0)}%',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontFamily: 'JetBrainsMono'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress / 100,
              minHeight: 8,
              color: course.isPremium ? colors.tertiary : colors.primary,
              backgroundColor: colors.outlineVariant,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            total == 0
                ? 'No classes yet.'
                : '$done of $total classes complete'
                    '${nextModule == null ? '' : ' · next: ${nextModule.title}'}',
            style: theme.textTheme.bodySmall,
          ),
          if (next != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                // The first lesson of the first unfinished class, whether it is
                // a video or a document — the same action as tapping it.
                onPressed: () => openModuleContent(
                  context,
                  ref,
                  courseId: course.id,
                  moduleId: next.module.id,
                  content: next.content,
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Continue learning'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
