/// Widget for the Courses feature.
///
/// Card representing one course in either the Explore or Purchased list.
library;

import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../course_format.dart';
import '../models/course_model.dart';
import 'course_hero.dart';

/// Displays a single [Course] as a large tappable card: the [CourseHero]
/// picture, then the title and instructor, then either the rating and price
/// (Explore) or "Continue learning" plus an access chip (Purchased) — driven
/// by [Course.hasAccess].
///
/// Paid ("premium") courses get a gold outline; free ones the plain hairline.
class CourseCard extends StatelessWidget {
  /// The course this card represents.
  final Course course;

  /// Callback executed when the card is tapped.
  final VoidCallback onTap;

  /// Constructs a [CourseCard] for the given [course].
  const CourseCard({super.key, required this.course, required this.onTap});

  /// The text of the access chip on purchased cards: "Lifetime access", or
  /// "N days access" when the course has a validity period.
  String get _accessLabel {
    final days = course.validityDays;
    return days == null ? 'Lifetime access' : '$days days access';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final premium = !course.isFree;
    final gold = AppTheme.goldFor(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: scheme.surfaceContainerLowest,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: premium ? gold : scheme.outlineVariant,
            width: premium ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CourseHero(course: course, height: 168),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, style: theme.textTheme.titleMedium),
                    if (course.instructorName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        course.instructorName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (course.hasAccess)
                      _buildPurchasedRow(context, gold)
                    else
                      _buildPriceRow(context, gold),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Rating + price row shown on Explore cards.
  Widget _buildPriceRow(BuildContext context, Color gold) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rated = course.averageRating != null && course.ratingCount > 0;

    return Row(
      children: [
        if (rated) ...[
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
            color: course.isFree ? scheme.primary : gold,
          ),
        ),
      ],
    );
  }

  /// "Continue learning →" plus the access chip, shown on Purchased cards.
  ///
  /// `GET /courses` (the list endpoint backing this card) never returns
  /// [Course.courseProgressPercent] — that field only comes from
  /// `GET /courses/{id}` — so a progress bar isn't shown here, only the
  /// continue hint; the detail screen shows the real progress.
  Widget _buildPurchasedRow(BuildContext context, Color gold) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            'Continue learning →',
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: scheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.all_inclusive_rounded,
                  size: 16, color: scheme.onTertiaryContainer),
              const SizedBox(width: 8),
              Text(
                _accessLabel,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onTertiaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
