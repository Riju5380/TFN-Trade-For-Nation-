import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/shell/widgets/dynamic_top_bar.dart';

void main() {
  group('initialsOf', () {
    test('uses the first and last word', () {
      expect(initialsOf('Srijit Santra'), 'SS');
      expect(initialsOf('  anita   kumari  rao '), 'AR');
    });

    test('handles one word, empty and missing names', () {
      expect(initialsOf('madonna'), 'M');
      expect(initialsOf(''), 'U');
      expect(initialsOf(null), 'U');
    });
  });

  group('TfnNavItem', () {
    testWidgets('shows its label, reports taps, and says when it is selected',
        (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Row(children: [
            Expanded(
              child: TfnNavItem(
                label: 'News',
                fallbackIcon: Icons.article,
                selected: true,
                onTap: () => taps++,
              ),
            ),
          ]),
        ),
      ));

      expect(find.text('News'), findsOneWidget);
      await tester.tap(find.byType(TfnNavItem));
      expect(taps, 1);
      final node = tester.getSemantics(find.byType(TfnNavItem));
      expect(node.label, 'News');
      expect(node.flagsCollection.isSelected, ui.Tristate.isTrue);
      expect(node.flagsCollection.isButton, isTrue);
      handle.dispose();
    });
  });
}
