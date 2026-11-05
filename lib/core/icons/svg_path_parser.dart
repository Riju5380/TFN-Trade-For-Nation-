/// Tiny SVG path-data parser used by the TFN icon set.
library;

import 'dart:math' as math;
import 'dart:ui';

final RegExp _numberPattern =
    RegExp(r'[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');

/// Turns SVG path data (the `d="..."` text of a `<path>`) into a Flutter
/// [Path].
///
/// Supports the commands the TFN icons use — `M L H V C S Q A Z`, in both
/// absolute (capital) and relative (lowercase) forms — including repeated
/// coordinate groups after one command letter (`l1 2 3 4`) and the compact
/// arc style where the two arc flags are single digits glued to what follows
/// (`a.5.5 0 01-.5.5`). The icons are drawn once as SVG in the design tool and
/// pasted here as text, so keeping the same format means the app draws exactly
/// what was designed. An unknown command throws a [FormatException].
Path parseSvgPath(String data) {
  final path = Path();
  var pos = 0;
  var x = 0.0, y = 0.0; // current point
  var startX = 0.0, startY = 0.0; // start of the current sub-path
  var lastCtrlX = 0.0, lastCtrlY = 0.0; // last cubic control, for S
  var lastCmd = '';
  String? cmd;

  bool isSeparator(String ch) =>
      ch == ' ' || ch == ',' || ch == '\n' || ch == '\t';
  void skipSeparators() {
    while (pos < data.length && isSeparator(data[pos])) {
      pos++;
    }
  }

  bool atNumber() {
    skipSeparators();
    if (pos >= data.length) return false;
    final ch = data[pos];
    return ch == '-' ||
        ch == '+' ||
        ch == '.' ||
        (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57);
  }

  double number() {
    skipSeparators();
    final match = _numberPattern.matchAsPrefix(data, pos);
    if (match == null) {
      throw FormatException('Expected a number at $pos in "$data"');
    }
    pos = match.end;
    return double.parse(match.group(0)!);
  }

  // An arc flag is exactly one character, '0' or '1', and may be glued to
  // the next value.
  bool flag() {
    skipSeparators();
    if (pos >= data.length || (data[pos] != '0' && data[pos] != '1')) {
      throw FormatException('Expected an arc flag at $pos in "$data"');
    }
    return data[pos++] == '1';
  }

  while (true) {
    skipSeparators();
    if (pos >= data.length) break;

    final ch = data[pos];
    if (RegExp(r'[A-Za-z]').hasMatch(ch)) {
      cmd = ch;
      pos++;
    } else if (cmd == null) {
      throw FormatException('Path must start with a command: "$data"');
    }
    final c = cmd;
    final rel = c == c.toLowerCase();
    final up = c.toUpperCase();

    if (up == 'Z') {
      path.close();
      x = startX;
      y = startY;
      lastCmd = 'Z';
      continue;
    }
    if (!'MLHVCSQA'.contains(up)) {
      throw FormatException('Unsupported SVG path command "$c"');
    }

    // One command letter can be followed by several coordinate groups.
    var first = true;
    while (atNumber()) {
      switch (up) {
        case 'M':
          final nx = number() + (rel ? x : 0), ny = number() + (rel ? y : 0);
          if (first) {
            path.moveTo(nx, ny);
            startX = nx;
            startY = ny;
          } else {
            path.lineTo(nx, ny); // extra pairs after M are implicit L
          }
          x = nx;
          y = ny;
        case 'L':
          x = number() + (rel ? x : 0);
          y = number() + (rel ? y : 0);
          path.lineTo(x, y);
        case 'H':
          x = number() + (rel ? x : 0);
          path.lineTo(x, y);
        case 'V':
          y = number() + (rel ? y : 0);
          path.lineTo(x, y);
        case 'C':
          final x1 = number() + (rel ? x : 0), y1 = number() + (rel ? y : 0);
          final x2 = number() + (rel ? x : 0), y2 = number() + (rel ? y : 0);
          final nx = number() + (rel ? x : 0), ny = number() + (rel ? y : 0);
          path.cubicTo(x1, y1, x2, y2, nx, ny);
          lastCtrlX = x2;
          lastCtrlY = y2;
          x = nx;
          y = ny;
        case 'S':
          // First control point mirrors the previous cubic's second one.
          final prevWasCubic = lastCmd == 'C' || lastCmd == 'S';
          final x1 = prevWasCubic ? 2 * x - lastCtrlX : x;
          final y1 = prevWasCubic ? 2 * y - lastCtrlY : y;
          final x2 = number() + (rel ? x : 0), y2 = number() + (rel ? y : 0);
          final nx = number() + (rel ? x : 0), ny = number() + (rel ? y : 0);
          path.cubicTo(x1, y1, x2, y2, nx, ny);
          lastCtrlX = x2;
          lastCtrlY = y2;
          x = nx;
          y = ny;
        case 'Q':
          final x1 = number() + (rel ? x : 0), y1 = number() + (rel ? y : 0);
          final nx = number() + (rel ? x : 0), ny = number() + (rel ? y : 0);
          path.quadraticBezierTo(x1, y1, nx, ny);
          x = nx;
          y = ny;
        case 'A':
          final rx = number(), ry = number(), rot = number();
          final large = flag(), sweep = flag();
          final nx = number() + (rel ? x : 0), ny = number() + (rel ? y : 0);
          path.arcToPoint(
            Offset(nx, ny),
            radius: Radius.elliptical(rx, ry),
            rotation: rot * math.pi / 180,
            largeArc: large,
            clockwise: sweep,
          );
          x = nx;
          y = ny;
      }
      first = false;
      lastCmd = up;
    }
  }
  return path;
}
