import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/storage/study_storage.dart';
import '../../courses/providers/courses_provider.dart';
import '../../courses/providers/lesson_study_provider.dart';
import '../../courses/providers/study_activity_provider.dart';
import '../../courses/utils/lesson_launcher.dart';

/// A slim card for returning students: the lesson to resume, or their first
/// purchased course to open. Hidden for a student with neither (the
/// "Courses for you" section below then leads).
class ContinueLearningCard extends ConsumerWidget {
  /// Constructs a [ContinueLearningCard].
  const ContinueLearningCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final last = ref.watch(studyActivityProvider).lastLesson;
    final purchased = ref.watch(purchasedCoursesProvider);

    const label = 'CONTINUE LEARNING';
    final String title;
    final String sub;
    final VoidCallback onTap;

    if (last != null) {
      title = last.lessonTitle;
      sub = last.courseTitle;
      onTap = () => openLessonVideo(
            context,
            ref,
            courseId: last.courseId,
            contentId: last.contentId,
          );
    } else if (purchased.isNotEmpty) {
      title = purchased.first.title;
      sub = 'Open your course';
      onTap = () => context.push('/courses/${purchased.first.id}');
    } else {
      return const SizedBox.shrink();
    }

    return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.primaryContainer, colors.surfaceContainerHigh],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(Icons.play_arrow_rounded,
                        size: 26, color: colors.onPrimary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'JetBrainsMono',
                            fontSize: 10,
                            letterSpacing: 0.8,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        _ResumeSubtitle(
                          lastContentId: last?.contentId,
                          fallback: sub,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      size: 22, color: colors.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ));
  }
}

/// The small grey line under the lesson title: "Course · Resume at 4:12"
/// when a saved position exists, otherwise just the [fallback] text.
class _ResumeSubtitle extends ConsumerWidget {
  final int? lastContentId;
  final String fallback;

  const _ResumeSubtitle({required this.lastContentId, required this.fallback});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final id = lastContentId;
    if (id == null) {
      return Text(fallback,
          maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    }
    return FutureBuilder<Duration?>(
      future: readResumePoint(ref.read(studyStorageProvider), id),
      builder: (context, snapshot) {
        final at = snapshot.data;
        final text = [
          if (fallback.isNotEmpty) fallback,
          if (at != null) 'Resume at ${_clock(at)}',
        ].join(' · ');
        return Text(text,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
      },
    );
  }

  /// `0:17` / `12:04` / `1:02:03`.
  static String _clock(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
  }
}
