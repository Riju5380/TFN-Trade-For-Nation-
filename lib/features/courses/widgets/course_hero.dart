import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tfn_premium_badge.dart';
import '../models/course_model.dart';

/// The picture area at the top of a course card.
///
/// If the course has a thumbnail it fills the area; otherwise (or if the
/// image fails to load) a soft green background with concentric rings and the
/// TFN logo tile is drawn instead. A category chip sits top-left and, for
/// paid courses, the gold PREMIUM badge top-right.
///
/// Shared by the Home "Courses for you" carousel and the Courses tab cards so
/// both look identical.
class CourseHero extends StatelessWidget {
  /// The course being shown.
  final Course course;

  /// Height of the picture area.
  final double height;

  /// Whether to draw the category chip and PREMIUM badge on the picture.
  /// The course detail page turns these off (it shows them below instead).
  final bool showBadges;

  /// An optional widget pinned to the picture's bottom-left corner (the
  /// course page puts the "Lifetime access" chip here).
  final Widget? bottomLeft;

  /// Constructs a [CourseHero].
  const CourseHero({
    super.key,
    required this.course,
    this.height = 150,
    this.showBadges = true,
    this.bottomLeft,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final thumbnailUrl = course.thumbnailUrl;
    final categoryName = course.category?.name;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (thumbnailUrl == null)
            _RingsBackground(height: height)
          else
            Image.network(
              thumbnailUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  _RingsBackground(height: height),
            ),
          if (bottomLeft != null)
            Positioned(left: 20, bottom: 18, child: bottomLeft!),
          if (showBadges && categoryName != null)
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  categoryName,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
            ),
          if (showBadges && !course.isFree)
            const Positioned(
              top: 12,
              right: 12,
              child: TfnPremiumBadge(compact: true),
            ),
        ],
      ),
    );
  }
}

/// The no-thumbnail background: green wash, rings, a faint tan circle in the
/// top-right corner and the TFN logo on a rounded tile in the middle.
class _RingsBackground extends StatelessWidget {
  final double height;

  const _RingsBackground({required this.height});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tile = height * 0.5;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer.withValues(alpha: 0.75),
            scheme.tertiaryContainer.withValues(alpha: 0.5),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: -height * 0.25,
            right: -height * 0.15,
            child: Container(
              width: height * 0.7,
              height: height * 0.7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.tertiary.withValues(alpha: 0.18),
              ),
            ),
          ),
          CustomPaint(
            size: Size.infinite,
            painter: _RingsPainter(scheme.primary.withValues(alpha: 0.25)),
          ),
          Container(
            width: tile,
            height: tile,
            padding: EdgeInsets.all(tile * 0.12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(tile * 0.28),
              border: Border.all(color: scheme.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: scheme.onSurface.withValues(alpha: 0.10),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Image.asset('assets/icon/icon.png', fit: BoxFit.contain),
          ),
        ],
      ),
    );
  }
}

/// Paints three thin concentric rings around the centre of the hero.
class _RingsPainter extends CustomPainter {
  final Color color;

  const _RingsPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    for (final factor in const [0.42, 0.72, 1.02]) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color.withValues(alpha: color.a * (1.25 - factor * 0.7));
      canvas.drawCircle(centre, size.height * factor / 1.4, paint);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter oldDelegate) => oldDelegate.color != color;
}
