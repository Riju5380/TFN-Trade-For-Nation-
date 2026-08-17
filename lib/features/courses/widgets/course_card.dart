/// Widget for the Courses feature.
///
/// Card representing one course in either the Explore or Purchased list.
library;

import 'package:flutter/material.dart';
import '../models/course_model.dart';
import 'rating_stars.dart';

/// Displays a single [Course] as a tappable card.
///
/// Shows the price + rating for Explore courses, or a progress row for
/// Purchased courses (driven by [Course.hasAccess]).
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
    final thumbnailUrl = course.thumbnailUrl;

    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: thumbnailUrl == null
                  ? _buildThumbnailFallback(theme)
                  : Image.network(
                      thumbnailUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _buildThumbnailFallback(theme),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (course.category != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8.0, vertical: 3.0),
                      decoration: BoxDecoration(
                        color:
                            theme.colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      child: Text(
                        course.category!.name,
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: theme.colorScheme.primary),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(course.title, style: theme.textTheme.titleSmall),
                  if (course.instructorName.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(course.instructorName,
                        style: theme.textTheme.bodySmall),
                  ],
                  const SizedBox(height: 8),
                  if (course.hasAccess)
                    _buildProgressRow(context)
                  else
                    _buildPriceRow(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Placeholder shown when a course has no thumbnail, or its image failed
  /// to load.
  Widget _buildThumbnailFallback(ThemeData theme) {
    return Container(
      color: theme.colorScheme.surfaceContainerHigh,
      child: Icon(Icons.broken_image,
          size: 48, color: theme.colorScheme.onSurfaceVariant),
    );
  }

  /// Price + rating row shown on Explore course cards.
  Widget _buildPriceRow(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        RatingStars(
            rating: course.averageRating, reviewCount: course.ratingCount),
        Text(
          course.isFree ? 'Free' : '₹${course.price.toStringAsFixed(0)}',
          style: theme.textTheme.titleSmall?.copyWith(
            fontFamily: 'JetBrainsMono',
            color: theme.colorScheme.primary,
          ),
        ),
      ],
    );
  }

  /// Progress row shown on Purchased course cards.
  ///
  /// `GET /courses` (the list endpoint backing this card) never returns
  /// [Course.courseProgressPercent] — that field only comes from
  /// `GET /courses/{id}` — so a real percentage isn't available here; show
  /// a "Continue learning" hint instead of a fake/stale progress bar.
  Widget _buildProgressRow(BuildContext context) {
    final theme = Theme.of(context);
    final progress = course.courseProgressPercent;

    if (progress == null) {
      return Text(
        'Continue learning →',
        style: theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.primary),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: progress / 100, minHeight: 6),
        ),
        const SizedBox(height: 4),
        Text('${progress.toStringAsFixed(0)}% complete',
            style: theme.textTheme.bodySmall),
      ],
    );
  }
}
