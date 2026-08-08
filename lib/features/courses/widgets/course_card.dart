/// Widget for the Courses feature.
///
/// Card representing one course in either the Explore or Purchased list.
library;

import 'package:flutter/material.dart';
import '../models/course_model.dart';
import 'rating_stars.dart';

/// Displays a single [Course] as a tappable card.
///
/// Shows the price + rating for Explore courses, or a progress bar for
/// Purchased courses (driven by [course.isPurchased]).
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
              child: Image.network(
                course.thumbnailUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: theme.colorScheme.surfaceContainerHigh,
                  child: Icon(Icons.broken_image,
                      size: 48, color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8.0, vertical: 3.0),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4.0),
                    ),
                    child: Text(
                      course.category,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: theme.colorScheme.primary),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(course.title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(course.instructor, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                  if (course.isPurchased)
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

  /// Price + rating row shown on Explore course cards.
  Widget _buildPriceRow(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        RatingStars(rating: course.rating, reviewCount: course.reviewCount),
        Text(
          '₹${course.price.toStringAsFixed(0)}',
          style: theme.textTheme.titleSmall?.copyWith(
            fontFamily: 'JetBrainsMono',
            color: theme.colorScheme.primary,
          ),
        ),
      ],
    );
  }

  /// Progress bar row shown on Purchased course cards.
  Widget _buildProgressRow(BuildContext context) {
    final theme = Theme.of(context);
    final progress = course.progressPercent;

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
