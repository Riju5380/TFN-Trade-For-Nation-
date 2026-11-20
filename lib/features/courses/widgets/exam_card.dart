/// Widget for the Courses feature.
///
/// Summary card for a course's exam, shown on the course detail screen.
library;

import 'package:flutter/material.dart';
import '../models/course_model.dart';

/// Displays one [CourseExam]'s summary: title, duration, pass marks, and
/// remaining attempts — greyed out with a locked message when
/// [CourseExam.unlocked] is `false`. [onTap] is only wired by the caller
/// when the exam is actually unlocked.
class ExamCard extends StatelessWidget {
  /// The exam to display.
  final CourseExam exam;

  /// Called when the card is tapped. Pass `null` (and rely on
  /// [CourseExam.unlocked] being false) to show the card as non-interactive.
  final VoidCallback? onTap;

  /// Constructs an [ExamCard] for the given [exam].
  const ExamCard({super.key, required this.exam, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unlocked = exam.unlocked;
    final subtitleColor = unlocked
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.outline;

    return Card(
      child: ListTile(
        leading: Icon(
          unlocked ? Icons.quiz_outlined : Icons.lock_outline_rounded,
          color:
              unlocked ? theme.colorScheme.primary : theme.colorScheme.outline,
        ),
        title: Text(
          exam.title,
          style: unlocked
              ? theme.textTheme.titleSmall
              : theme.textTheme.titleSmall?.copyWith(color: subtitleColor),
        ),
        subtitle: Text(
          unlocked
              ? '${exam.durationMinutes} min · Pass: ${exam.passMarks}/${exam.totalMarks} · '
                  '${exam.attemptsRemaining == null ? "Unlimited attempts" : "${exam.attemptsRemaining} attempts left"}'
              : 'Complete the course to unlock this exam.',
          style: theme.textTheme.bodySmall?.copyWith(color: subtitleColor),
        ),
        onTap: unlocked ? onTap : null,
      ),
    );
  }
}
