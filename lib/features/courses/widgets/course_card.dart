/// Widget for the Courses feature.
///
/// Card representing one course in either the Explore or Purchased list.
library;

import 'package:flutter/material.dart';
import '../../../core/utils/rupee_format.dart';
import '../models/course_model.dart';
import 'course_access_chip.dart';
import '../../../core/widgets/app_banner.dart';
import 'premium_badge.dart';

/// Displays a single [Course] as a tappable card: a banner (with the
/// category and, for premium courses, a gold badge), then the title and
/// instructor, then a footer that depends on [Course.hasAccess]:
/// rating + price for Explore, progress + access time for Purchased.
class CourseCard extends StatelessWidget {
  /// The course this card represents.
  final Course course;

  /// Callback executed when the card is tapped.
  final VoidCallback onTap;

  /// Constructs a [CourseCard] for the given [course].
  const CourseCard({super.key, required this.course, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final premium = course.isPremium;
    final gold = theme.colorScheme.tertiary;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      // Premium courses get a gold frame and a soft gold glow.
      shape: premium
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: gold, width: 1.5),
            )
          : null,
      elevation: premium ? 6 : null,
      shadowColor: premium ? gold.withValues(alpha: 0.35) : null,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBanner(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (course.instructorName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      course.instructorName,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                  const SizedBox(height: 12),
                  course.hasAccess
                      ? _buildProgressFooter(context)
                      : _buildPriceFooter(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The banner with the category label (top-left) and the premium badge
  /// (top-right) laid over it.
  Widget _buildBanner(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final category = course.category;

    return SizedBox(
      height: 150,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppBannerImage(imageUrl: course.thumbnailUrl),
          if (category != null)
            Positioned(
              left: 12,
              top: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  // A translucent surface keeps the label readable on any
                  // picture, in both light and dark mode.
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
          if (course.isPremium)
            const Positioned(right: 12, top: 12, child: PremiumBadge()),
        ],
      ),
    );
  }

  /// Rating (left) and price (right), shown on Explore cards.
  Widget _buildPriceFooter(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rating = course.averageRating;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (rating == null)
          Text(
            'No ratings yet',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
          )
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star_rounded, size: 18, color: colors.secondary),
              const SizedBox(width: 4),
              Text(
                rating.toStringAsFixed(1),
                style: theme.textTheme.labelLarge
                    ?.copyWith(color: colors.onSurface),
              ),
              Text(
                ' (${course.ratingCount})',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        Text(
          course.isFree ? 'Free' : formatRupees(course.price),
          style: theme.textTheme.titleMedium?.copyWith(
            fontFamily: 'JetBrainsMono',
            // Premium prices are gold; free is brand green; the rest neutral.
            color: course.isPremium
                ? colors.tertiary
                : (course.isFree ? colors.primary : colors.onSurface),
          ),
        ),
      ],
    );
  }

  /// Progress bar + access chip, shown on Purchased cards.
  ///
  /// `GET /courses` (the list endpoint backing this card) never returns
  /// [Course.courseProgressPercent] — that field only comes from
  /// `GET /courses/{id}` — so when it is missing there is no bar, just a
  /// "Continue learning" hint, rather than a fake or stale percentage.
  Widget _buildProgressFooter(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = course.courseProgressPercent;
    final barColor = course.isPremium ? colors.tertiary : colors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (progress != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: (progress / 100).clamp(0.0, 1.0),
              minHeight: 6,
              color: barColor,
              backgroundColor: colors.outlineVariant,
            ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                progress == null
                    ? 'Continue learning →'
                    : (progress == 0
                        ? 'Not started'
                        : '${progress.toStringAsFixed(0)}% complete'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: progress == null
                      ? colors.primary
                      : colors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            CourseAccessChip(course: course),
          ],
        ),
      ],
    );
  }
}
