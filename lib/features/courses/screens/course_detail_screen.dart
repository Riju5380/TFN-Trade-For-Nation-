/// Detail screen for a single course in TFN (Trade For Nation).
///
/// One page for both kinds of visitor, per REQUIREMENTS.md §6:
/// - **Explore** (course not owned): hero, title, stats, the average rating,
///   about, a locked curriculum, and a bottom bar with the price and a Buy /
///   Enroll button.
/// - **Purchased** (has access): the same top, then a progress card with a
///   "Continue learning" button, a card to rate the course, the average
///   rating, the curriculum with completion checkboxes, and the exam.
///
/// Premium courses (priced above ₹10,000) add gold accents. Fetches by
/// [courseId] via [courseDetailProvider] — no `Course` object is passed
/// through the route (see `app_router.dart`'s `:id`-based route), so this
/// screen always shows fresh `has_access`/progress rather than a possibly
/// stale snapshot.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/auto_refresh.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/rupee_format.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../models/course_model.dart';
import '../providers/course_detail_provider.dart';
import '../providers/course_exams_provider.dart';
import '../widgets/certificate_card.dart';
import '../widgets/course_hero.dart';
import '../widgets/course_progress_card.dart';
import '../widgets/course_rating_card.dart';
import '../widgets/course_rating_summary.dart';
import '../widgets/course_stat_tiles.dart';
import '../widgets/exam_card.dart';
import '../widgets/module_section.dart';

/// Displays full detail for the course identified by [courseId].
class CourseDetailScreen extends ConsumerStatefulWidget {
  /// The id of the course to show — from the `/courses/:id` route.
  final int courseId;

  /// Constructs a [CourseDetailScreen] for the given [courseId].
  const CourseDetailScreen({super.key, required this.courseId});

  @override
  ConsumerState<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends ConsumerState<CourseDetailScreen> {
  /// How far down the page must be scrolled before the status bar gets a
  /// solid background (about when the hero has gone past it).
  static const double _scrimThreshold = 120;

  final ScrollController _scroll = ScrollController();

  /// Whether the page has been scrolled far enough to need the status-bar
  /// strip.
  bool _scrolled = false;

  int get courseId => widget.courseId;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Flips [_scrolled] when the page crosses the threshold, so the strip fades
  /// in/out without rebuilding on every pixel.
  void _onScroll() {
    final scrolled = _scroll.hasClients && _scroll.offset > _scrimThreshold;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
  }

  /// Wraps the page in [AutoRefresh] so the course (progress, access, rating,
  /// exams) updates itself while the student has it open.
  @override
  Widget build(BuildContext context) {
    return AutoRefresh(
      interval: const Duration(seconds: 30),
      onRefresh: () async {
        await ref
            .read(courseDetailProvider(courseId).notifier)
            .refreshSilently();
        // Exams only exist for owned courses; re-fetch them with the course.
        if (ref.read(courseDetailProvider(courseId)).course?.hasAccess ??
            false) {
          ref.invalidate(courseExamsProvider(courseId));
        }
      },
      child: _buildPage(context),
    );
  }

  Widget _buildPage(BuildContext context) {
    final state = ref.watch(courseDetailProvider(courseId));
    final course = state.course;

    // Before the course has loaded there is no hero to hold a back button, so
    // show a plain app bar with loading / error content.
    if (course == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _buildPlaceholder(ref, state),
      );
    }

    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: Stack(
        children: [
          RefreshIndicator(
            // Pull-to-refresh sits below the hero's status-bar padding.
            edgeOffset: top,
            onRefresh: () =>
                ref.read(courseDetailProvider(courseId).notifier).refresh(),
            child: SingleChildScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CourseHero(course: course),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    child: _buildContent(context, ref, state, course),
                  ),
                ],
              ),
            ),
          ),
          // Once the hero has scrolled away, a solid strip sits behind the
          // clock and battery icons so page content never shows through them.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: top,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _scrolled ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: ColoredBox(
                  color: Theme.of(context).scaffoldBackgroundColor,
                ),
              ),
            ),
          ),
          // Back button, pinned so it is reachable at any scroll position.
          Positioned(
            left: 12,
            top: top + 8,
            child: IconButton(
              tooltip: 'Back',
              onPressed: () => context.pop(),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0x73000000),
                foregroundColor: Colors.white,
                minimumSize: const Size(44, 44),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 22),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          course.hasAccess ? null : _BuyBar(courseId: courseId, state: state),
    );
  }

  /// Loading spinner or the error message with a retry.
  Widget _buildPlaceholder(WidgetRef ref, CourseDetailState state) {
    if (state.loadError != null) {
      return AppInlineMessage(
        message: state.loadError!,
        icon: Icons.error_outline_rounded,
        onRetry: () =>
            ref.read(courseDetailProvider(courseId).notifier).fetch(),
      );
    }
    return const Center(child: CircularProgressIndicator());
  }

  /// Everything under the hero, in order.
  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    CourseDetailState state,
    Course course,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title block
        if (course.category != null) ...[
          _CategoryChip(name: course.category!.name),
          const SizedBox(height: 10),
        ],
        Text(course.title, style: theme.textTheme.headlineMedium),
        if (course.isPremium) ...[
          const SizedBox(height: 10),
          Container(
            width: 56,
            height: 3,
            decoration: BoxDecoration(
              color: colors.tertiary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
        if (course.instructorName.isNotEmpty) ...[
          const SizedBox(height: 12),
          _InstructorRow(name: course.instructorName),
        ],
        const SizedBox(height: 16),
        CourseStatTiles(course: course),
        const SizedBox(height: 16),

        // Owners: progress + rating
        if (course.hasAccess) ...[
          CourseProgressCard(course: course),
          const SizedBox(height: 12),
          CourseRatingCard(courseId: courseId),
          if (course.courseCompleted == true) ...[
            const SizedBox(height: 12),
            const CertificateCard(),
          ],
          const SizedBox(height: 12),
        ],

        // Everyone: what students think
        CourseRatingSummary(course: course),

        // About
        if (course.description.isNotEmpty) ...[
          const SizedBox(height: 20),
          const _SectionHeader(title: 'About this course'),
          Text(
            course.description,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
          ),
        ],

        // Curriculum
        const SizedBox(height: 20),
        const _SectionHeader(title: 'Curriculum'),
        if (state.moduleError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child:
                Text(state.moduleError!, style: TextStyle(color: colors.error)),
          ),
        for (var i = 0; i < course.modules.length; i++)
          ModuleSection(
            module: course.modules[i],
            courseId: courseId,
            hasAccess: course.hasAccess,
            number: i + 1,
            showConsumeHint: course.hasAccess &&
                !course.modules[i].isCompleted &&
                !course.modules[i].allContentConsumed(state.consumedContentIds),
            onMarkComplete: !course.hasAccess ||
                    state.completingModuleIds.contains(course.modules[i].id) ||
                    !course.modules[i]
                        .allContentConsumed(state.consumedContentIds)
                ? null
                : () => ref
                    .read(courseDetailProvider(courseId).notifier)
                    .completeModule(course.modules[i].id),
          ),

        // Exam
        if (course.hasAccess) ...[
          const SizedBox(height: 12),
          const _SectionHeader(title: 'Exam'),
          _ExamSection(courseId: courseId),
        ],
      ],
    );
  }
}

/// Small green pill with the course's category name.
class _CategoryChip extends StatelessWidget {
  final String name;

  const _CategoryChip({required this.name});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        name,
        style: theme.textTheme.labelSmall
            ?.copyWith(color: theme.colorScheme.primary),
      ),
    );
  }
}

/// A small round initial plus "by <instructor>".
class _InstructorRow extends StatelessWidget {
  final String name;

  const _InstructorRow({required this.name});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            name.characters.first.toUpperCase(),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text('by $name', style: theme.textTheme.bodyMedium),
        ),
      ],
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

/// The bottom bar for a course the user doesn't own yet: the price on the
/// left and "Buy Course" (real Razorpay checkout, §5.22–5.23) or "Enroll —
/// Free" (§5.21) on the right. Premium courses show a gold price and button.
class _BuyBar extends ConsumerWidget {
  final int courseId;
  final CourseDetailState state;

  const _BuyBar({required this.courseId, required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final course = state.course!;
    final notifier = ref.read(courseDetailProvider(courseId).notifier);
    final gold = course.isPremium;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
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
                      style: TextStyle(color: colors.error)),
                ),
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Price', style: theme.textTheme.bodySmall),
                      Text(
                        course.isFree ? 'Free' : formatRupees(course.price),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontFamily: 'JetBrainsMono',
                          fontWeight: FontWeight.w500,
                          color: gold ? colors.tertiary : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: gold ? colors.tertiary : null,
                        foregroundColor: gold ? colors.onTertiary : null,
                      ),
                      onPressed: state.isPurchasing
                          ? null
                          : () => course.isFree
                              ? notifier.enroll()
                              : notifier.purchase(),
                      child: state.isPurchasing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              course.isFree ? 'Enroll — Free' : 'Buy Course'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bold section label used between the about, curriculum and exam sections.
class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
