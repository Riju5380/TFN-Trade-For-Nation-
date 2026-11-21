import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../courses/course_format.dart';
import '../../courses/models/course_model.dart';
import '../../courses/widgets/course_hero.dart';

/// A course card for Home's horizontal "Courses for you" carousel: the
/// [CourseHero] picture on top, then the title, rating and price.
///
/// Paid ("premium") courses get a gold outline and gold price; free courses
/// use the plain hairline border and a green "Free". Tapping opens the
/// course.
class FeaturedCourseCard extends StatelessWidget {
  /// The course to show.
  final Course course;

  /// Constructs a [FeaturedCourseCard].
  const FeaturedCourseCard({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final premium = !course.isFree;
    final gold = AppTheme.goldFor(context);

    return Material(
      color: scheme.surfaceContainerLowest,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: premium ? gold : scheme.outlineVariant,
          width: premium ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => context.push('/courses/${course.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CourseHero(course: course, height: 150),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (course.averageRating != null &&
                          course.ratingCount > 0) ...[
                        Icon(Icons.star_rounded, size: 18, color: gold),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          courseRatingLabel(course),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        coursePriceLabel(course),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          fontWeight: FontWeight.w700,
                          color: premium ? gold : scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
