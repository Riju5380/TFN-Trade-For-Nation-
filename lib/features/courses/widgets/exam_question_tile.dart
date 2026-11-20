/// Widget for the Courses feature.
///
/// One exam question with a single-select list of its options.
library;

import 'package:flutter/material.dart';
import '../models/course_model.dart';

/// Displays one [ExamQuestion] and lets the user pick one option.
///
/// Renders `mcq` and `true_false` identically — the API doc says both
/// question types should be shown as a plain single-select list, so this
/// widget never branches on [ExamQuestion.questionType].
class ExamQuestionTile extends StatelessWidget {
  /// The question to display.
  final ExamQuestion question;

  /// The number of this question within the exam (1-based), shown as a label.
  final int number;

  /// The currently-selected option id, or `null` if unanswered.
  final int? selectedOptionId;

  /// Called with the tapped option's id when the user picks an answer.
  final ValueChanged<int> onSelect;

  /// Constructs an [ExamQuestionTile] for the given [question].
  const ExamQuestionTile({
    super.key,
    required this.question,
    required this.number,
    required this.selectedOptionId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Q$number. ${question.questionText}',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text('${question.marks} mark(s)', style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            for (final option in question.options)
              RadioListTile<int>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(option.optionText),
                value: option.id,
                groupValue: selectedOptionId,
                onChanged: (value) => onSelect(value!),
              ),
          ],
        ),
      ),
    );
  }
}
