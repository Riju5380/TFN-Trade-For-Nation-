/// Exam-taking screen for TFN (Trade For Nation).
///
/// A focused, no-bottom-nav flow reached from a course detail screen's
/// unlocked [ExamCard] — see `docs/COURSES_GUIDE.md` Part B's framing of exams as "a
/// separate top-level flow", not something reached through module content.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../models/course_model.dart';
import '../providers/exam_attempt_provider.dart';
import '../widgets/exam_question_tile.dart';

/// Displays one exam's questions, lets the user pick answers, and shows the
/// scored result after submitting (§5.17/§5.18).
class ExamScreen extends ConsumerWidget {
  /// The exam to take.
  final int examId;

  /// Constructs an [ExamScreen] for the given [examId].
  const ExamScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examAttemptProvider(examId));
    final exam = state.exam;

    return Scaffold(
      appBar: TfnAppBar(pageTitle: exam?.title ?? 'Exam'),
      body: _buildBody(context, ref, state),
    );
  }

  Widget _buildBody(
      BuildContext context, WidgetRef ref, ExamAttemptState state) {
    if (state.isLoading && state.exam == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.loadError != null && state.exam == null) {
      return AppInlineMessage(
        message: state.loadError!,
        icon: Icons.error_outline_rounded,
        onRetry: () => ref.read(examAttemptProvider(examId).notifier).load(),
      );
    }

    final exam = state.exam!;

    if (!exam.unlocked) {
      // Should be unreachable — the course detail screen only wires a tap
      // target onto an unlocked ExamCard — but handled gracefully in case
      // of a stale deep link or a race with the backend.
      return const AppInlineMessage(
        message: 'Complete the course before you can take this exam.',
        icon: Icons.lock_outline_rounded,
      );
    }

    if (state.result != null) {
      return _ResultPanel(result: state.result!);
    }

    if (exam.attemptsRemaining == 0) {
      return const AppInlineMessage(
        message: 'You have no attempts remaining for this exam.',
        icon: Icons.block_rounded,
      );
    }

    return _QuestionForm(examId: examId, state: state);
  }
}

/// The question list + Submit button, shown before an attempt is submitted.
class _QuestionForm extends ConsumerWidget {
  final int examId;
  final ExamAttemptState state;

  const _QuestionForm({required this.examId, required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exam = state.exam!;
    final answeredCount = state.selectedOptionByQuestion.values
        .where((optionId) => optionId != null)
        .length;

    return Column(
      children: [
        if (state.submitError != null)
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.errorContainer,
            padding: const EdgeInsets.all(12.0),
            child: Text(
              state.submitError!,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer),
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: exam.questions.length,
            itemBuilder: (context, index) {
              final question = exam.questions[index];
              return ExamQuestionTile(
                question: question,
                number: index + 1,
                selectedOptionId: state.selectedOptionByQuestion[question.id],
                onSelect: (optionId) => ref
                    .read(examAttemptProvider(examId).notifier)
                    .selectOption(question.id, optionId),
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: FilledButton(
              onPressed: state.isSubmitting
                  ? null
                  : () =>
                      ref.read(examAttemptProvider(examId).notifier).submit(),
              child: state.isSubmitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(
                      'Submit ($answeredCount/${exam.questions.length} answered)'),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shown after a successful submission — score, pass/fail, and a hint about
/// where to check for a certificate.
class _ResultPanel extends StatelessWidget {
  final ExamAttempt result;

  const _ResultPanel({required this.result});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPassed = result.isPassed;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isPassed ? Icons.check_circle_rounded : Icons.cancel_rounded,
              size: 56,
              color: isPassed ? Colors.green : theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              isPassed ? 'You passed!' : 'You did not pass.',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text('Score: ${result.score}/${result.totalMarks} '
                '(pass mark: ${result.passMarks})'),
            if (isPassed) ...[
              const SizedBox(height: 16),
              Text(
                'If this course is fully complete, a certificate has been '
                'generated and is pending admin approval — check your '
                'Certificates tab once it\'s approved.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
