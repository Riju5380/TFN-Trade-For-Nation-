/// Riverpod provider for taking one exam.
///
/// Kept as its own provider (not nested inside course detail) — exam-taking
/// has an independent multi-step lifecycle (load questions → track
/// per-question selections → submit → score) that shouldn't rebuild the
/// whole course detail screen on every answer tap, and
/// `docs/COURSES_GUIDE.md` Part B explicitly frames exams as "a separate top-level
/// flow", reached via its own screen rather than through module content.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_model.dart';
import '../repository/course_repository.dart';
import 'certificates_provider.dart';

/// One exam-attempt screen's current state.
class ExamAttemptState {
  /// The exam, with its questions (§5.17), or `null` before the first load.
  final CourseExam? exam;

  /// This user's past attempts at this exam (§5.19), newest first.
  final List<ExamAttempt> history;

  /// The currently-selected option id for each question, keyed by question
  /// id. A missing entry means "not yet answered" (sent as `null` on submit).
  final Map<int, int?> selectedOptionByQuestion;

  /// True while the initial load is in flight.
  final bool isLoading;

  /// The most recent load failure's message, or `null` — typically a 403
  /// ("not unlocked") or 404, both shown as a terminal state.
  final String? loadError;

  /// True while a submission is in flight.
  final bool isSubmitting;

  /// The most recent submission failure's message, or `null` — a 403
  /// (attempts exhausted or retry cooldown) already contains a
  /// user-facing message, shown verbatim.
  final String? submitError;

  /// The just-submitted attempt's result, once a submission succeeds.
  final ExamAttempt? result;

  /// Constructs an [ExamAttemptState].
  const ExamAttemptState({
    this.exam,
    this.history = const [],
    this.selectedOptionByQuestion = const {},
    this.isLoading = false,
    this.loadError,
    this.isSubmitting = false,
    this.submitError,
    this.result,
  });

  /// Copies this state, replacing only the fields passed in.
  ExamAttemptState copyWith({
    CourseExam? exam,
    List<ExamAttempt>? history,
    Map<int, int?>? selectedOptionByQuestion,
    bool? isLoading,
    String? loadError,
    bool clearLoadError = false,
    bool? isSubmitting,
    String? submitError,
    bool clearSubmitError = false,
    ExamAttempt? result,
  }) {
    return ExamAttemptState(
      exam: exam ?? this.exam,
      history: history ?? this.history,
      selectedOptionByQuestion:
          selectedOptionByQuestion ?? this.selectedOptionByQuestion,
      isLoading: isLoading ?? this.isLoading,
      loadError: clearLoadError ? null : (loadError ?? this.loadError),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError: clearSubmitError ? null : (submitError ?? this.submitError),
      result: result ?? this.result,
    );
  }
}

/// [StateNotifier] managing one exam attempt's [ExamAttemptState], keyed by
/// exam id via [examAttemptProvider]'s `.family`.
class ExamAttemptNotifier extends StateNotifier<ExamAttemptState> {
  final CourseRepository _repository;
  final Ref _ref;
  final int examId;

  /// Constructs an [ExamAttemptNotifier] and immediately loads the exam.
  ExamAttemptNotifier(this._repository, this._ref, this.examId)
      : super(const ExamAttemptState()) {
    load();
  }

  /// Fetches the exam's questions (§5.17) and this user's attempt history
  /// (§5.19) together.
  Future<void> load() async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoading: true, clearLoadError: true);
    try {
      final results = await Future.wait([
        _repository.fetchExamDetail(examId, token: token),
        _repository.fetchExamAttempts(examId, token: token),
      ]);
      state = state.copyWith(
        exam: results[0] as CourseExam,
        history: results[1] as List<ExamAttempt>,
        isLoading: false,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      state = state.copyWith(isLoading: false, loadError: e.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        loadError: 'Something went wrong loading this exam.',
      );
    }
  }

  /// Records the user's choice of [optionId] for [questionId] — pure local
  /// state, no network call.
  void selectOption(int questionId, int? optionId) {
    state = state.copyWith(selectedOptionByQuestion: {
      ...state.selectedOptionByQuestion,
      questionId: optionId,
    });
  }

  /// Submits the current answers (§5.18).
  ///
  /// On a pass, invalidates [certificatesProvider] so the Certificates tab
  /// doesn't serve a stale cached fetch if the user checks it moments
  /// later — the certificate itself is still `pending` at this point
  /// (§9.3), so this doesn't make one visible early, it just guarantees the
  /// next real check re-fetches instead of reusing an old result.
  Future<void> submit() async {
    final token = _ref.read(authProvider).token;
    final exam = state.exam;
    if (token == null || exam == null) return;

    final answers = [
      for (final question in exam.questions)
        ExamAnswer(
          questionId: question.id,
          selectedOptionId: state.selectedOptionByQuestion[question.id],
        ),
    ];

    state = state.copyWith(isSubmitting: true, clearSubmitError: true);
    try {
      final attempt =
          await _repository.submitExamAttempt(examId, answers, token: token);
      state = state.copyWith(isSubmitting: false, result: attempt);
      if (attempt.isPassed) {
        _ref.invalidate(certificatesProvider);
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      state = state.copyWith(isSubmitting: false, submitError: e.message);
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        submitError: 'Something went wrong submitting this attempt.',
      );
    }
  }
}

/// Provider exposing one exam attempt's [ExamAttemptState] and
/// [ExamAttemptNotifier], keyed by exam id.
final examAttemptProvider =
    StateNotifierProvider.family<ExamAttemptNotifier, ExamAttemptState, int>(
        (ref, examId) {
  return ExamAttemptNotifier(ref.watch(courseRepositoryProvider), ref, examId);
});
