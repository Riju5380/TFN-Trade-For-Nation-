/// Shared banner widgets (courses, news).
///
/// The picture at the top of a course/news card or page, with a branded
/// fallback for courses that have no picture.
library;

import 'package:flutter/material.dart';

/// The default banner: a soft green gradient, faint concentric rings and the
/// TFN logo on a rounded tile.
///
/// Used whenever a course has no banner image, or its image is loading or
/// failed to load. It is deliberately topic-neutral (no charts), because the
/// catalogue holds more than trading courses — e.g. meditation. It fills
/// whatever space it is given and scales the logo tile with it.
class AppDefaultBanner extends StatelessWidget {
  /// Constructs a [AppDefaultBanner].
  const AppDefaultBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // ClipRect: the outer rings are bigger than the banner and would
    // otherwise be painted over whatever sits below it (e.g. a card title).
    return ClipRect(
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [colors.primaryContainer, colors.surfaceContainerHigh],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              // The logo tile is about 45% of the banner height, kept within a
              // sensible range so it looks right on a card and on a course page.
              final tile = (box.maxHeight * 0.45).clamp(40.0, 96.0);
              return CustomPaint(
                painter: _RingsPainter(
                  ring: colors.primary,
                  glow: colors.secondary,
                ),
                child: Center(
                  child: Container(
                    width: tile,
                    height: tile,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(tile * 0.25),
                      border: Border.all(color: colors.outlineVariant),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.all(tile * 0.14),
                    child: Image.asset(
                      'assets/images/tfn_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Paints three faint rings around the centre plus a soft warm circle in the
/// top-right corner.
class _RingsPainter extends CustomPainter {
  final Color ring;
  final Color glow;

  const _RingsPainter({required this.ring, required this.glow});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unit = size.height;

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    // Each ring is a little wider and fainter than the one inside it.
    const radii = [0.41, 0.61, 0.83];
    const alphas = [0.28, 0.2, 0.13];
    for (var i = 0; i < radii.length; i++) {
      stroke.color = ring.withValues(alpha: alphas[i]);
      canvas.drawCircle(center, unit * radii[i], stroke);
    }

    canvas.drawCircle(
      Offset(size.width * 0.86, size.height * 0.15),
      unit * 0.22,
      Paint()..color = glow.withValues(alpha: 0.16),
    );
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.ring != ring || old.glow != glow;
}

/// Shows [imageUrl] filling its space, or the [AppDefaultBanner] when
/// there is no URL, while the picture loads, or if it fails to load.
class AppBannerImage extends StatelessWidget {
  /// The course picture's address, or `null` when the course has none.
  final String? imageUrl;

  /// Constructs a [AppBannerImage].
  const AppBannerImage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null || url.isEmpty) return const AppDefaultBanner();

    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      // While the picture downloads, show the branded banner instead of a
      // blank box, so the card never looks empty.
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : const AppDefaultBanner(),
      errorBuilder: (context, error, stackTrace) => const AppDefaultBanner(),
    );
  }
}
