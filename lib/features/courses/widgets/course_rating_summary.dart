import 'package:flutter/material.dart';
import '../models/course_model.dart';

/// The "what do students think" card: the average rating as a big number,
/// five stars, and how many ratings it is based on.
///
/// This is all the API provides (`average_rating` and `rating_count`): there
/// is no review text and no per-star breakdown, so none is shown. For someone
/// who has not bought the course the card also explains why they can't rate
/// it yet.
class CourseRatingSummary extends StatelessWidget {
  /// The course whose rating to show.
  final Course course;

  /// Constructs a [CourseRatingSummary].
  const CourseRatingSummary({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final average = course.averageRating;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // The big number only appears once there is an average; with no
              // ratings the stars and the message are enough.
              if (average != null) ...[
                Text(
                  average.toStringAsFixed(1),
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontSize: 44,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StarRow(rating: average ?? 0, size: 20),
                    const SizedBox(height: 6),
                    Text(
                      average == null
                          ? 'No ratings yet'
                          : 'Average of ${course.ratingCount} '
                              '${course.ratingCount == 1 ? 'rating' : 'ratings'}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!course.hasAccess) ...[
            const SizedBox(height: 12),
            Divider(color: colors.outlineVariant, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.lock_outline_rounded,
                    size: 16, color: colors.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Students who buy this course can rate it.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Five read-only stars filled to [rating] (half stars rounded to the nearest
/// half), in the brand saffron.
class _StarRow extends StatelessWidget {
  final double rating;
  final double size;

  const _StarRow({required this.rating, required this.size});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondary;

    return Semantics(
      label: 'Rated ${rating.toStringAsFixed(1)} out of 5',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                rating >= i
                    ? Icons.star_rounded
                    : (rating >= i - 0.5
                        ? Icons.star_half_rounded
                        : Icons.star_border_rounded),
                size: size,
                color: color,
              ),
          ],
        ),
      ),
    );
  }
}
