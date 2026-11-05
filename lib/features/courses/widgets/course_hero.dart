import 'package:flutter/material.dart';
import '../models/course_model.dart';
import 'course_access_chip.dart';
import '../../../core/widgets/app_banner.dart';
import 'premium_badge.dart';

/// The banner at the top of a course page: the course picture (or a branded
/// fallback) and a badge at the bottom-left. (The back button is drawn by the
/// screen itself so it stays pinned while the page scrolls.)
///
/// The badge is the gold PREMIUM pill for a premium course that is not yet
/// owned, or the access chip ("Lifetime access", "12 days left"...) once it
/// is owned. Premium courses also get a gold edge along the bottom.
class CourseHero extends StatelessWidget {
  /// The course to show.
  final Course course;

  /// Constructs a [CourseHero].
  const CourseHero({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final thumbnailUrl = course.thumbnailUrl;
    final top = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: 210 + top,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Picture, or the branded default banner as fallback.
          AppBannerImage(imageUrl: thumbnailUrl),

          // A scrim so the back button and badge stay readable on any picture.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x73000000),
                  Color(0x00000000),
                  Color(0x8C000000)
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),

          Positioned(
            left: 20,
            bottom: 16,
            child: course.hasAccess
                ? CourseAccessChip(course: course)
                : (course.isPremium
                    ? const PremiumBadge()
                    : const SizedBox.shrink()),
          ),

          if (course.isPremium)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(height: 3, color: colors.tertiary),
            ),
        ],
      ),
    );
  }
}
