/// Widget for the Courses feature.
///
/// Small reusable star-rating display used on course cards and detail screens.
library;

import 'package:flutter/material.dart';

/// Displays a row of 5 stars filled up to [rating] (out of 5), plus the
/// numeric rating and an optional [reviewCount] in parentheses.
///
/// [rating] is `null` when a course has no ratings yet (§5.12) — rendered as
/// "No ratings yet" rather than a misleading `★ 0.0`.
class RatingStars extends StatelessWidget {
  /// Star rating out of 5, or `null` for "No ratings yet".
  final double? rating;

  /// Number of reviews this rating is based on, shown in parentheses if given.
  final int? reviewCount;

  /// Constructs a [RatingStars] widget.
  const RatingStars({super.key, required this.rating, this.reviewCount});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rating = this.rating;

    if (rating == null) {
      return Text(
        'No ratings yet',
        style: theme.textTheme.labelMedium
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (index) {
          final starValue = index + 1;
          IconData icon;
          if (rating >= starValue) {
            icon = Icons.star_rounded;
          } else if (rating >= starValue - 0.5) {
            icon = Icons.star_half_rounded;
          } else {
            icon = Icons.star_border_rounded;
          }
          return Icon(icon, size: 16, color: theme.colorScheme.secondary);
        }),
        const SizedBox(width: 4),
        Text(
          rating.toStringAsFixed(1),
          style: theme.textTheme.labelMedium?.copyWith(
            fontFamily: theme.textTheme.bodyMedium?.fontFamily,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
        if (reviewCount != null)
          Text(' ($reviewCount)', style: theme.textTheme.bodySmall),
      ],
    );
  }
}
