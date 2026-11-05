/// TFN's own icon set: a simple outline "body" with a small market detail
/// drawn inside it (a rising line, bars, candlesticks, sound waves).
///
/// The shapes were designed as SVG on a 24x24 grid; [TfnIconShape] keeps the
/// same path text and [TfnIcon] paints it, so there are no image files and no
/// extra packages, and the icons take the surrounding theme colours.
library;

import 'package:flutter/material.dart';
import 'svg_path_parser.dart';

/// The two layers of one icon, as SVG path data on a 24x24 grid.
class TfnIconShape {
  /// The outline of the icon. Filled with a soft tint when the icon is active.
  final String body;

  /// The small detail drawn inside the body (always just a stroke).
  final String detail;

  /// Constructs a [TfnIconShape].
  const TfnIconShape({required this.body, required this.detail});

  static final Map<TfnIconShape, (Path, Path)> _cache = {};

  /// The parsed [body] and [detail] paths (parsed once, then reused).
  (Path, Path) get paths => _cache.putIfAbsent(
        this,
        () => (parseSvgPath(body), parseSvgPath(detail)),
      );
}

/// The shapes of every icon in the set.
abstract final class TfnIcons {
  /// House with a rising line as its door.
  static const home = TfnIconShape(
    body:
        'M3.5 11 12 3.5l8.5 7.5v8.5a1.5 1.5 0 0 1-1.5 1.5H5a1.5 1.5 0 0 1-1.5-1.5Z',
    detail: 'M8.5 17.5l2.6-3 2 1.6 3.4-4.2M14.6 11.9h1.9v1.9',
  );

  /// Speech bubble holding three rising bars.
  static const chat = TfnIconShape(
    body:
        'M4 6.5A2.5 2.5 0 0 1 6.5 4h11A2.5 2.5 0 0 1 20 6.5v7a2.5 2.5 0 0 1-2.5 2.5H11l-4.5 4V16A2.5 2.5 0 0 1 4 13.5Z',
    detail: 'M8.5 12.5v-1.5M12 12.5V9M15.5 12.5V7.5',
  );

  /// Open book with page lines.
  static const courses = TfnIconShape(
    body:
        'M3 6.5c3-1.2 6-1.2 9 .8 3-2 6-2 9-.8V18c-3-1.2-6-1.2-9 .8-3-2-6-2-9-.8Z',
    detail: 'M12 7.3v11.5M6 10.8l3 .5M15 11.3l3-.5',
  );

  /// Newspaper with two candlesticks.
  static const news = TfnIconShape(
    body:
        'M5 4.5h11.5A1.5 1.5 0 0 1 18 6v13.5H6.5A1.5 1.5 0 0 1 5 18ZM18 9h1.5a1.5 1.5 0 0 1 1.5 1.5V18a1.5 1.5 0 0 1-1.5 1.5H18',
    detail: 'M9.3 7.5v9.5M8 10h2.6v4H8ZM13.8 6.8v8M12.5 8.5h2.6v3.5h-2.6Z',
  );

  /// Megaphone with sound waves (Live calls).
  static const liveCalls = TfnIconShape(
    body: 'M4 10v4a1 1 0 001 1h2.5l7 4V5l-7 4H5a1 1 0 00-1 1Z',
    detail: 'M18 9.5a3.5 3.5 0 010 5M20.5 7a7 7 0 010 10',
  );

  /// Page with text lines (My notes).
  static const notes = TfnIconShape(
    body: 'M6 3.5h9l3 3V20a.5.5 0 01-.5.5h-11A.5.5 0 016 20Z',
    detail: 'M9 11h6M9 14.5h6M9 18h3',
  );

  /// Medal with a tick and ribbon (Certificates).
  static const certificate = TfnIconShape(
    body: 'M12 3.5a5 5 0 100 10 5 5 0 000-10Z',
    detail: 'M9 13l-1 7.5 4-2 4 2-1-7.5M10 8.5l1.5 1.5L14 7',
  );

  /// Headset.
  static const support = TfnIconShape(
    body:
        'M4 12.5h3V18H5.5A1.5 1.5 0 0 1 4 16.5ZM20 12.5h-3V18h1.5a1.5 1.5 0 0 0 1.5-1.5Z',
    detail: 'M5 12.5V12a7 7 0 0 1 14 0v.5M18.5 18c0 1.8-2 2.8-5 2.8',
  );
}

/// Draws a [TfnIconShape] at [size], in [color] (or the surrounding icon
/// colour).
///
/// When [active] is true the icon is drawn bolder (thicker line) and its body
/// gets a soft tint of [color] — used for the selected bottom-bar tab.
class TfnIcon extends StatelessWidget {
  /// Which icon to draw.
  final TfnIconShape shape;

  /// Width and height in logical pixels.
  final double size;

  /// Line and tint colour; defaults to the ambient [IconTheme] colour.
  final Color? color;

  /// Whether to draw the bold "selected" look.
  final bool active;

  /// Constructs a [TfnIcon].
  const TfnIcon(
    this.shape, {
    super.key,
    this.size = 24,
    this.color,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? IconTheme.of(context).color ?? Colors.black;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _TfnIconPainter(shape, resolved, active),
      ),
    );
  }
}

class _TfnIconPainter extends CustomPainter {
  final TfnIconShape shape;
  final Color color;
  final bool active;

  const _TfnIconPainter(this.shape, this.color, this.active);

  @override
  void paint(Canvas canvas, Size size) {
    // The icons are drawn on a 24-unit grid; scale to the requested size.
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);

    final (body, detail) = shape.paths;
    // Active icons are bolder: a thicker line and a stronger tint.
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = active ? 2.3 : 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    if (active) {
      canvas.drawPath(
        body,
        Paint()
          ..style = PaintingStyle.fill
          ..color = color.withValues(alpha: 0.3),
      );
    }
    canvas.drawPath(body, stroke);
    canvas.drawPath(detail, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TfnIconPainter old) =>
      old.shape != shape || old.color != color || old.active != active;
}
