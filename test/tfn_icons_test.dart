import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/icons/svg_path_parser.dart';
import 'package:tfn/core/icons/tfn_icons.dart';

/// Tight bounds of [path], found by sampling points along it. (`Path.getBounds`
/// includes curve control points, so an arc can report a bigger box than the
/// line actually drawn.)
Rect _drawnBounds(Path path) {
  Rect? box;
  for (final metric in path.computeMetrics()) {
    for (var d = 0.0; d <= metric.length; d += 0.1) {
      final p = metric.getTangentForOffset(d)!.position;
      box = box == null
          ? Rect.fromPoints(p, p)
          : box.expandToInclude(Rect.fromPoints(p, p));
    }
  }
  return box ?? Rect.zero;
}

void main() {
  group('parseSvgPath', () {
    test('absolute and relative lines make the expected shape', () {
      final box = parseSvgPath('M2 2 L10 2 v8 h-8 Z').getBounds();
      expect(box, const Rect.fromLTRB(2, 2, 10, 10));
    });

    test('repeated coordinate groups after one command are all used', () {
      final box = parseSvgPath('M0 0l5 0 0 5 -5 0z').getBounds();
      expect(box, const Rect.fromLTRB(0, 0, 5, 5));
    });

    test('arcs and curves stay inside their end points\' neighbourhood', () {
      final box = parseSvgPath('M4 12a8 8 0 0 1 16 0').getBounds();
      expect(box.left, closeTo(4, 0.01));
      expect(box.right, closeTo(20, 0.01));
      expect(box.top, closeTo(4, 0.1)); // top of the half circle
    });

    test('arc flags glued to the next value are read correctly', () {
      // "01-.5.5" = large 0, sweep 1, then the end point (-.5, .5).
      final box = parseSvgPath('M1 1a.5.5 0 01-.5.5').getBounds();
      expect(box.left, closeTo(0.5, 0.01));
      expect(box.bottom, closeTo(1.5, 0.01));
    });

    test('an unsupported command is reported, not silently skipped', () {
      expect(() => parseSvgPath('M0 0 T1 1'), throwsFormatException);
    });
  });

  group('TfnIcons', () {
    const all = {
      'home': TfnIcons.home,
      'chat': TfnIcons.chat,
      'courses': TfnIcons.courses,
      'news': TfnIcons.news,
      'support': TfnIcons.support,
      'liveCalls': TfnIcons.liveCalls,
      'notes': TfnIcons.notes,
      'certificate': TfnIcons.certificate,
    };

    for (final entry in all.entries) {
      test('${entry.key} parses and fits the 24x24 grid', () {
        final (body, detail) = entry.value.paths;
        for (final box in [_drawnBounds(body), _drawnBounds(detail)]) {
          expect(box.isEmpty, isFalse);
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.top, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(24));
          expect(box.bottom, lessThanOrEqualTo(24));
        }
      });
    }

    testWidgets('TfnIcon draws at the requested size, active or not',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Row(children: [
          TfnIcon(TfnIcons.home, size: 30),
          TfnIcon(TfnIcons.news, size: 24, active: true, color: Colors.green),
        ]),
      ));
      expect(tester.getSize(find.byType(TfnIcon).first), const Size(30, 30));
      expect(tester.takeException(), isNull);
    });
  });
}
