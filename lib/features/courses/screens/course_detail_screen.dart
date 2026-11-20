/// Detail screen for a single course in TFN (Trade For Nation).
///
/// Shows description, module checklist, exam, and either a Buy button (no
/// access) or progress + rating + certificate state (has access), per
/// REQUIREMENTS.md §6. Fetches by [courseId] via [courseDetailProvider] —
/// no `Course` object is passed through the route anymore (see
/// `app_router.dart`'s `:id`-based route), so this screen always shows
/// fresh `has_access`/progress rather than a possibly-stale snapshot.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../models/course_model.dart';
import '../providers/course_detail_provider.dart';
import '../providers/course_exams_provider.dart';
import '../widgets/certificate_card.dart';
import '../widgets/exam_card.dart';
import '../widgets/module_section.dart';
import '../widgets/rating_stars.dart';

/// Displays full detail for the course identified by [courseId].
class CourseDetailScreen extends ConsumerWidget {
  /// The id of the course to show — from the `/courses/:id` route.
  final int courseId;

  /// Constructs a [CourseDetailScreen] for the given [courseId].
  const CourseDetailScreen({super.key, required this.courseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(courseDetailProvider(courseId));

    return Scaffold(
      appBar: TfnAppBar(pageTitle: state.course?.title ?? 'Course Detail'),
      body: _buildBody(context, ref, state),
      bottomNavigationBar: state.course == null || state.course!.hasAccess
          ? null
          : _BuyButton(courseId: courseId, state: state),
    );
  }

  Widget _buildBody(
      BuildContext context, WidgetRef ref, CourseDetailState state) {
    if (state.isLoading && state.course == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.loadError != null && state.course == null) {
      return AppInlineMessage(
        message: state.loadError!,
        icon: Icons.error_outline_rounded,
        onRetry: () =>
            ref.read(courseDetailProvider(courseId).notifier).fetch(),
      );
    }

    final course = state.course!;
    return RefreshIndicator(
      onRefresh: () =>
          ref.read(courseDetailProvider(courseId).notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildThumbnail(context, course),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (course.category != null)
                    _buildCategoryChip(context, course),
                  const SizedBox(height: 8),
                  Text(course.title,
                      style: Theme.of(context).textTheme.headlineSmall),
                  if (course.instructorName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('by ${course.instructorName}',
                        style: Theme.of(context).textTheme.bodyMedium),
                  ],
                  const SizedBox(height: 8),
                  RatingStars(
                      rating: course.averageRating,
                      reviewCount: course.ratingCount),
                  if (course.hasAccess)
                    _RatingPicker(courseId: courseId, state: state),
                  const Divider(height: 32),
                  if (course.description.isNotEmpty) ...[
                    Text(course.description,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(height: 1.6)),
                    const SizedBox(height: 16),
                  ],
                  if (course.hasAccess) _buildProgress(context, course),
                  if (course.courseCompleted == true) ...[
                    const SizedBox(height: 16),
                    const CertificateCard(),
                  ],
                  const SizedBox(height: 24),
                  _SectionHeader(title: 'Modules (${course.modules.length})'),
                  if (state.moduleError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Text(state.moduleError!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    ),
                  for (final module in course.modules)
                    ModuleSection(
                      module: module,
                      courseId: courseId,
                      showConsumeHint: course.hasAccess &&
                          !module.isCompleted &&
                          !module.allContentConsumed(state.consumedContentIds),
                      onMarkComplete: !course.hasAccess ||
                              state.completingModuleIds.contains(module.id) ||
                              !module
                                  .allContentConsumed(state.consumedContentIds)
                          ? null
                          : () => ref
                              .read(courseDetailProvider(courseId).notifier)
                              .completeModule(module.id),
                    ),
                  if (course.hasAccess) ...[
                    const SizedBox(height: 16),
                    const _SectionHeader(title: 'Exam'),
                    _ExamSection(courseId: courseId),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail(BuildContext context, Course course) {
    final theme = Theme.of(context);
    final thumbnailUrl = course.thumbnailUrl;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: thumbnailUrl == null
          ? Container(
              color: theme.colorScheme.surfaceContainerHigh,
              child: Icon(Icons.broken_image,
                  size: 48, color: theme.colorScheme.onSurfaceVariant),
            )
          : Image.network(
              thumbnailUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: theme.colorScheme.surfaceContainerHigh,
                child: Icon(Icons.broken_image,
                    size: 48, color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
    );
  }

  Widget _buildCategoryChip(BuildContext context, Course course) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Text(
        course.category!.name,
        style: theme.textTheme.labelSmall
            ?.copyWith(color: theme.colorScheme.primary),
      ),
    );
  }

  Widget _buildProgress(BuildContext context, Course course) {
    final progress = course.courseProgressPercent ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: progress / 100, minHeight: 8),
        ),
        const SizedBox(height: 4),
        Text('${progress.toStringAsFixed(0)}% complete',
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Row of 5 tappable stars letting the user pick, then submit, their own
/// rating (§5.15) — only rendered when [Course.hasAccess] is true. Tapping a
/// star only updates the local [_selectedStars] preview (filled up to that
/// value, blank/outline the rest) — nothing is sent until the submit button
/// is pressed, so the user can see and change their pick first.
class _RatingPicker extends ConsumerStatefulWidget {
  final int courseId;
  final CourseDetailState state;

  const _RatingPicker({required this.courseId, required this.state});

  @override
  ConsumerState<_RatingPicker> createState() => _RatingPickerState();
}

class _RatingPickerState extends ConsumerState<_RatingPicker> {
  /// The star count the user has picked but not yet submitted (0 = none
  /// picked yet).
  int _selectedStars = 0;

  Future<void> _submit() async {
    await ref
        .read(courseDetailProvider(widget.courseId).notifier)
        .rate(_selectedStars);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;

    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Rate this course: ', style: theme.textTheme.bodySmall),
              ...List.generate(5, (index) {
                final starValue = index + 1;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                      maxWidth: 24,
                      maxHeight: 24,
                    ),
                    style: const ButtonStyle(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(
                      starValue <= _selectedStars
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 20,
                      color: Colors.amber,
                    ),
                    onPressed: state.isRating
                        ? null
                        : () => setState(() => _selectedStars = starValue),
                  ),
                );
              }),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Submit rating',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 26,
                  minHeight: 26,
                  maxWidth: 26,
                  maxHeight: 26,
                ),
                style: const ButtonStyle(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: state.isRating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2.0),
                      )
                    : const Icon(Icons.check_circle_rounded, size: 22),
                color: theme.colorScheme.primary,
                onPressed:
                    state.isRating || _selectedStars == 0 ? null : _submit,
              ),
            ],
          ),
          if (state.ratingError != null)
            Text(state.ratingError!,
                style: TextStyle(color: theme.colorScheme.error)),
        ],
      ),
    );
  }
}

/// The course's single exam, shown greyed-out with a locked message when
/// not yet unlocked (§9.2) — a course has at most one exam going forward.
class _ExamSection extends ConsumerWidget {
  final int courseId;

  const _ExamSection({required this.courseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final examsAsync = ref.watch(courseExamsProvider(courseId));

    return examsAsync.when(
      data: (exams) {
        if (exams.isEmpty) {
          return Text('No exam available for this course yet.',
              style: Theme.of(context).textTheme.bodySmall);
        }
        final exam = exams.first;
        return ExamCard(
          exam: exam,
          onTap: exam.unlocked ? () => context.push('/exams/${exam.id}') : null,
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12.0),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (error, _) => Text('Could not load this course\'s exam.',
          style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

/// The bottom bar action for a course the user doesn't have access to yet —
/// "Enroll — Free" for a free course (§5.21), or "Buy Course — ₹X" for a
/// priced one (real Razorpay checkout, §5.22–5.23).
class _BuyButton extends ConsumerWidget {
  final int courseId;
  final CourseDetailState state;

  const _BuyButton({required this.courseId, required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = state.course!;
    final notifier = ref.read(courseDetailProvider(courseId).notifier);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.purchaseError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(state.purchaseError!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: state.isPurchasing
                    ? null
                    : () =>
                        course.isFree ? notifier.enroll() : notifier.purchase(),
                child: state.isPurchasing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(course.isFree
                        ? 'Enroll — Free'
                        : 'Buy Course — ₹${course.price.toStringAsFixed(0)}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bold section label used between the description, modules, and exam
/// sections on the detail screen.
class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}
