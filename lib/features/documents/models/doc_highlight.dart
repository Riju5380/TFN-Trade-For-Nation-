/// Data models for text highlights drawn on lesson documents.
library;

import 'package:flutter/painting.dart';

/// The colours a learner can highlight text with.
enum HighlightColor {
  /// Classic marker yellow.
  yellow(Color(0xFFFFD54F), 'Yellow'),

  /// Soft green.
  green(Color(0xFF81C784), 'Green'),

  /// Pink.
  pink(Color(0xFFF48FB1), 'Pink'),

  /// Light blue.
  blue(Color(0xFF64B5F6), 'Blue');

  const HighlightColor(this.color, this.label);

  /// The marker colour (drawn semi-transparent over the text).
  final Color color;

  /// A short name for accessibility labels.
  final String label;
}

/// A rectangle in PDF page coordinates, where the origin is the page's
/// bottom-left corner and `top` is greater than `bottom`.
///
/// Stored in page coordinates (not screen pixels) so a highlight stays in the
/// right place at every zoom level and screen size.
class HighlightRect {
  /// Left edge.
  final double left;

  /// Top edge (greater than [bottom]).
  final double top;

  /// Right edge.
  final double right;

  /// Bottom edge.
  final double bottom;

  /// Constructs a [HighlightRect].
  const HighlightRect(this.left, this.top, this.right, this.bottom);

  /// The rectangle's height (always positive for a valid rect).
  double get height => top - bottom;

  /// This rectangle as `[left, top, right, bottom]` for JSON storage.
  List<double> toJson() => [left, top, right, bottom];

  /// Reads a rectangle back from `[left, top, right, bottom]`, or `null` if
  /// the data is malformed.
  static HighlightRect? fromJson(Object? json) {
    if (json is! List || json.length != 4) return null;
    final values = <double>[];
    for (final v in json) {
      if (v is! num) return null;
      values.add(v.toDouble());
    }
    return HighlightRect(values[0], values[1], values[2], values[3]);
  }
}

/// Turns the per-character rectangles of a text selection into one rectangle
/// per line of text, so the highlight hugs the selected words instead of
/// drawing a box for every letter (or one big box over several lines).
///
/// Characters are treated as being on the same line when they overlap
/// vertically by more than half of the shorter one's height. Rectangles that
/// are empty or invalid (zero or negative height) are ignored.
List<HighlightRect> mergeRectsIntoLines(List<HighlightRect> rects) {
  final lines = <HighlightRect>[];

  for (final rect in rects) {
    if (rect.height <= 0 || rect.right < rect.left) continue;

    var merged = false;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final overlap = (rect.top < line.top ? rect.top : line.top) -
          (rect.bottom > line.bottom ? rect.bottom : line.bottom);
      final shorter = rect.height < line.height ? rect.height : line.height;
      if (overlap > shorter * 0.5) {
        lines[i] = HighlightRect(
          rect.left < line.left ? rect.left : line.left,
          rect.top > line.top ? rect.top : line.top,
          rect.right > line.right ? rect.right : line.right,
          rect.bottom < line.bottom ? rect.bottom : line.bottom,
        );
        merged = true;
        break;
      }
    }
    if (!merged) lines.add(rect);
  }
  return lines;
}

/// One highlight a learner made on a lesson document.
class DocHighlight {
  /// Unique id (creation time in microseconds, as text).
  final String id;

  /// The lesson (module content) the document belongs to.
  final int contentId;

  /// The page number (1-based) the highlight is on.
  final int page;

  /// The highlighted areas, one rectangle per line of text.
  final List<HighlightRect> rects;

  /// The marker colour.
  final HighlightColor color;

  /// The highlighted text, shown in the highlights list.
  final String text;

  /// When the highlight was made.
  final DateTime createdAt;

  /// Constructs a [DocHighlight].
  const DocHighlight({
    required this.id,
    required this.contentId,
    required this.page,
    required this.rects,
    required this.color,
    required this.text,
    required this.createdAt,
  });

  /// Converts this highlight to JSON for storage.
  Map<String, dynamic> toJson() => {
        'id': id,
        'contentId': contentId,
        'page': page,
        'rects': [for (final r in rects) r.toJson()],
        'color': color.name,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  /// Reads a highlight back from JSON, or `null` when malformed (so one bad
  /// entry can never hide all the others).
  static DocHighlight? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final contentId = json['contentId'];
    final page = json['page'];
    final rawRects = json['rects'];
    final color = json['color'];
    final text = json['text'];
    final createdAt = json['createdAt'];
    if (id is! String ||
        contentId is! int ||
        page is! int ||
        rawRects is! List ||
        color is! String ||
        text is! String ||
        createdAt is! String) {
      return null;
    }
    final date = DateTime.tryParse(createdAt);
    if (date == null) return null;
    final rects = [
      for (final r in rawRects)
        if (HighlightRect.fromJson(r) case final rect?) rect,
    ];
    return DocHighlight(
      id: id,
      contentId: contentId,
      page: page,
      rects: rects,
      color: HighlightColor.values.firstWhere(
        (c) => c.name == color,
        orElse: () => HighlightColor.yellow,
      ),
      text: text,
      createdAt: date,
    );
  }
}
