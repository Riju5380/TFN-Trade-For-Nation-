/// Detail screen for a single course in TFN (Trade For Nation).
///
/// Shows description, curriculum, exam, and either a Buy button (no access)
/// or progress + rating + certificate state (has access), per
/// REQUIREMENTS.md §6. Fetches by [courseId] via [courseDetailProvider] —
/// no `Course` object is passed through the route anymore (see
/// `app_router.dart`'s `:id`-based route), so this screen always shows
/// fresh `has_access`/progress rather than a possibly-stale snapshot.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_section_label.dart';
import '../course_format.dart';
import '../models/course_model.dart';
import '../providers/course_detail_provider.dart';
import '../providers/course_exams_provider.dart';
import '../widgets/certificate_card.dart';
import '../widgets/course_hero.dart';
import '../widgets/exam_card.dart';
import '../widgets/module_content_tile.dart';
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
      body: Stack(
        children: [
          _buildBody(context, ref, state),
          // Back button floating over the picture (the page has no app bar).
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0x99000000),
                  shape: BoxShape.circle,
                ),
                child: const BackButton(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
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

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final course = state.course!;
    final gold = AppTheme.goldFor(context);

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(courseDetailProvider(courseId).notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Picture, with the access chip bottom-left, and a gold rule
            // under it for paid courses.
            CourseHero(
              course: course,
              height: 300,
              showBadges: false,
              bottomLeft: course.hasAccess ? _AccessChip(course: course) : null,
            ),
            if (!course.isFree) Container(height: 4, color: gold),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (course.category != null) _CategoryTag(course: course),
                  const SizedBox(height: 14),
                  Text(course.title, style: theme.textTheme.headlineLarge),
                  const SizedBox(height: 12),
                  Container(
                    width: 64,
                    height: 4,
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                  ),
                  if (course.instructorName.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _InstructorRow(name: course.instructorName),
                  ],
                  if (!course.hasAccess) ...[
                    const SizedBox(height: 12),
                    RatingStars(
                      rating: course.averageRating,
                      reviewCount: course.ratingCount,
                    ),
                  ],
                  const SizedBox(height: 20),
                  _StatTiles(course: course),
                  if (course.hasAccess) ...[
                    const SizedBox(height: 18),
                    _ProgressCard(courseId: courseId, course: course),
                    const SizedBox(height: 14),
                    _RatingCard(
                      courseId: courseId,
                      state: state,
                      averageRating: course.averageRating,
                      ratingCount: course.ratingCount,
                    ),
                  ],
                  if (course.courseCompleted == true) ...[
                    const SizedBox(height: 16),
                    const CertificateCard(),
                  ],
                  if (course.description.isNotEmpty) ...[
                    const TfnSectionLabel('About this course'),
                    Text(
                      course.description,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.6,
                      ),
                    ),
                  ],
                  TfnSectionLabel('Curriculum (${course.modules.length})'),
                  if (state.moduleError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Text(state.moduleError!,
                          style: TextStyle(color: scheme.error)),
                    ),
                  for (final module in course.modules)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      // A Material (not a coloured Container) so the
                      // ExpansionTile's tap ripple paints on this card
                      // instead of being hidden behind it. Flutter 3.50
                      // asserts on the Container version.
                      child: Material(
                        color: scheme.surfaceContainerLowest,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: scheme.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ModuleSection(
                          module: module,
                          courseId: courseId,
                          showConsumeHint: course.hasAccess &&
                              !module.isCompleted &&
                              !module
                                  .allContentConsumed(state.consumedContentIds),
                          onMarkComplete: !course.hasAccess ||
                                  state.completingModuleIds
                                      .contains(module.id) ||
                                  !module.allContentConsumed(
                                      state.consumedContentIds)
                              ? null
                              : () => ref
                                  .read(courseDetailProvider(courseId).notifier)
                                  .completeModule(module.id),
                        ),
                      ),
                    ),
                  if (course.hasAccess) ...[
                    const TfnSectionLabel('Exam'),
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
}

/// The "Lifetime access" (or "N days access") chip drawn on the picture of a
/// course the user owns.
class _AccessChip extends StatelessWidget {
  final Course course;

  const _AccessChip({required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final days = course.validityDays;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.all_inclusive_rounded,
              size: 22, color: scheme.onTertiaryContainer),
          const SizedBox(width: 8),
          Text(
            days == null ? 'Lifetime access' : '$days days access',
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.onTertiaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// The small green mono category tag above the title.
class _CategoryTag extends StatelessWidget {
  final Course course;

  const _CategoryTag({required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Text(
          course.category!.name,
          style: theme.textTheme.labelMedium?.copyWith(
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// "(T) by TFN Group": an initial in a green circle, then the instructor.
class _InstructorRow extends StatelessWidget {
  final String name;

  const _InstructorRow({required this.name});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Text(
            name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase(),
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            'by $name',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

/// Three small tiles: duration, students, and number of modules.
class _StatTiles extends StatelessWidget {
  final Course course;

  const _StatTiles({required this.course});

  @override
  Widget build(BuildContext context) {
    final modules = course.modules.length;

    return Row(
      children: [
        Expanded(
          child: _StatTile(
            icon: Icons.schedule_rounded,
            value: course.duration ?? '—',
            label: 'Duration',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            icon: Icons.groups_rounded,
            value: '${course.studentCount}',
            label: 'Students',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            icon: Icons.layers_outlined,
            value: modules == 1 ? '1 module' : '$modules modules',
            label: 'Curriculum',
          ),
        ),
      ],
    );
  }
}

/// One stat tile: green icon, bold value, grey label.
class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 26, color: scheme.primary),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// The "YOUR PROGRESS" card: gold bar, how many modules are done, which is
/// next, and a "Continue learning" button that opens the next lesson.
class _ProgressCard extends ConsumerWidget {
  final int courseId;
  final Course course;

  const _ProgressCard({required this.courseId, required this.course});

  /// The next module the user still has to finish (first one not marked
  /// complete), or `null` when every module is done.
  CourseModule? get _nextModule {
    for (final module in course.modules) {
      if (!module.isCompleted) return module;
    }
    return null;
  }

  /// The first unlocked video/document lesson of [module], or `null`.
  ModuleContent? _firstOpenable(CourseModule module) {
    for (final content in module.contents) {
      final kind = content.payloadKind;
      if (!content.locked &&
          content.canBeConsumed &&
          (kind == ContentPayloadKind.video ||
              kind == ContentPayloadKind.link ||
              kind == ContentPayloadKind.document)) {
        return content;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final gold = AppTheme.goldFor(context);
    final progress = (course.courseProgressPercent ?? 0).clamp(0, 100);
    final total = course.modules.length;
    final done = course.modules.where((m) => m.isCompleted).length;
    final next = _nextModule;
    final target = next == null ? null : _firstOpenable(next);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'YOUR PROGRESS',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: gold,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
              Text(
                '${progress.toStringAsFixed(0)}%',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            child: LinearProgressIndicator(
              value: progress / 100,
              minHeight: 10,
              backgroundColor: scheme.surfaceContainerHigh,
              color: gold,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            next == null
                ? 'All $total classes complete'
                : '$done of $total classes complete · next: ${next.title}',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (target != null) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () =>
                    openModuleContent(context, ref, courseId, next!.id, target),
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

/// The "Rate this course" card (§5.15), only drawn when [Course.hasAccess] is
/// true. Tapping a star only updates the local preview (filled up to that
/// value, outline the rest) — nothing is sent until Submit is pressed, so
/// the user can see and change their pick first.
class _RatingCard extends ConsumerStatefulWidget {
  final int courseId;
  final CourseDetailState state;
  final double? averageRating;
  final int ratingCount;

  const _RatingCard({
    required this.courseId,
    required this.state,
    required this.averageRating,
    required this.ratingCount,
  });

  @override
  ConsumerState<_RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends ConsumerState<_RatingCard> {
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
    final scheme = theme.colorScheme;
    final gold = AppTheme.goldFor(context);
    final state = widget.state;
    final average = widget.averageRating;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rate this course', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Tap a star, then submit. You can change it any time.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var starValue = 1; starValue <= 5; starValue++)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(
                    starValue <= _selectedStars
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 40,
                    color: gold,
                  ),
                  onPressed: state.isRating
                      ? null
                      : () => setState(() => _selectedStars = starValue),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            // No fixed height: the theme's button padding plus the text needs
            // about 58px, and forcing less clips the label.
            width: double.infinity,
            child: Tooltip(
              message: 'Submit rating',
              child: FilledButton(
                onPressed:
                    state.isRating || _selectedStars == 0 ? null : _submit,
                child: state.isRating
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Submit'),
              ),
            ),
          ),
          if (state.ratingError != null) ...[
            const SizedBox(height: 8),
            Text(state.ratingError!, style: TextStyle(color: scheme.error)),
          ],
          if (average != null && widget.ratingCount > 0) ...[
            const SizedBox(height: 10),
            Text(
              'Average ${average.toStringAsFixed(1)} from '
              '${widget.ratingCount} ${widget.ratingCount == 1 ? 'rating' : 'ratings'}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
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
              style: Theme.of(context).textTheme.bodyMedium);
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
          style: Theme.of(context).textTheme.bodyMedium),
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
    final scheme = Theme.of(context).colorScheme;
    final course = state.course!;
    final notifier = ref.read(courseDetailProvider(courseId).notifier);

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (state.purchaseError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text(state.purchaseError!,
                      style: TextStyle(color: scheme.error)),
                ),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: FilledButton(
                  onPressed: state.isPurchasing
                      ? null
                      : () => course.isFree
                          ? notifier.enroll()
                          : notifier.purchase(),
                  child: state.isPurchasing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(course.isFree
                          ? 'Enroll — Free'
                          : 'Buy Course — ${formatRupees(course.price)}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
