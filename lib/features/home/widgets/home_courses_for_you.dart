import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/utils/rupee_format.dart';
import '../../../core/widgets/app_banner.dart';
import '../../courses/models/course_model.dart';
import '../../courses/providers/courses_provider.dart';
import '../../courses/widgets/premium_badge.dart';

/// "Courses for you": a sideways row of courses the student has not bought
/// yet, each showing its banner, category, rating and price. This is the
/// main place on Home that leads to a purchase, so it sits right under the
/// greeting. Hidden while there is nothing to show (still loading, or the
/// student already owns every course).
class HomeCoursesForYou extends ConsumerWidget {
  /// Constructs a [HomeCoursesForYou].
  const HomeCoursesForYou({super.key});

  /// How many courses to show before "See all".
  static const int maxCourses = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final courses = ref.watch(exploreCoursesProvider);
    if (courses.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Courses for you',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20)),
            TextButton(
              onPressed: () => context.go('/courses'),
              style: TextButton.styleFrom(
                foregroundColor: colors.primary,
                minimumSize: const Size(44, 44),
              ),
              child: const Text('See all'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        // Bleeds to the screen edges so the next card peeks in and the row
        // clearly scrolls sideways.
        SizedBox(
          height: 226,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: courses.length.clamp(0, maxCourses),
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => HomeCourseCard(
              course: courses[i],
              onTap: () => context.push('/courses/${courses[i].id}'),
            ),
          ),
        ),
      ],
    );
  }
}

/// One course in the "Courses for you" row.
class HomeCourseCard extends StatelessWidget {
  /// The course to show.
  final Course course;

  /// Called when the card is tapped.
  final VoidCallback onTap;

  /// Constructs a [HomeCourseCard].
  const HomeCourseCard({super.key, required this.course, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final premium = course.isPremium;
    final rating = course.averageRating;
    final category = course.category;

    return SizedBox(
      width: 236,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        // Premium courses get the gold frame and glow, as on the Courses tab.
        shape: premium
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colors.tertiary, width: 1.5),
              )
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colors.outlineVariant),
              ),
        elevation: premium ? 6 : 0,
        shadowColor: premium ? colors.tertiary.withValues(alpha: 0.35) : null,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 118,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppBannerImage(imageUrl: course.thumbnailUrl),
                    if (category != null)
                      Positioned(
                        left: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.surface.withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            category.name,
                            style: TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontSize: 11,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ),
                    if (premium)
                      const Positioned(
                          right: 10, top: 10, child: PremiumBadge()),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (rating == null)
                          Text('New',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: colors.onSurfaceVariant))
                        else
                          // Flexible so a long rating never pushes the price
                          // out of the card.
                          Flexible(
                              child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.star_rounded,
                                  size: 16, color: colors.secondary),
                              const SizedBox(width: 3),
                              Text(rating.toStringAsFixed(1),
                                  style: theme.textTheme.labelLarge),
                              Flexible(
                                child: Text(
                                  ' (${course.ratingCount})',
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant),
                                ),
                              ),
                            ],
                          )),
                        const SizedBox(width: 8),
                        Text(
                          course.isFree ? 'Free' : formatRupees(course.price),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontFamily: 'JetBrainsMono',
                            color: premium
                                ? colors.tertiary
                                : (course.isFree
                                    ? colors.primary
                                    : colors.onSurface),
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
      ),
    );
  }
}
