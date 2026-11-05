import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';
import 'package:tfn/features/courses/widgets/lesson_study_panels.dart';

/// Mimics the video screen's body: a title above and a button below the note
/// bar that both disappear while the keyboard is open (`hideExtras`).
///
/// When [useKeys] is false the children have no keys, which is how the screen
/// was before the fix.
class _Host extends StatelessWidget {
  final bool hideExtras;
  final bool useKeys;
  final ValueNotifier<VideoPlayerValue> video;

  const _Host({
    required this.hideExtras,
    required this.useKeys,
    required this.video,
  });

  Key? _k(String name) => useKeys ? ValueKey(name) : null;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const SizedBox(height: 40, child: Text('player')),
            if (!hideExtras)
              Padding(
                key: _k('title'),
                padding: const EdgeInsets.all(8),
                child: const Text('Lesson title'),
              ),
            Padding(
              key: _k('tabs'),
              padding: const EdgeInsets.all(8),
              child: const Text('tabs'),
            ),
            Expanded(key: _k('panel'), child: const Text('panel')),
            LessonAddNoteBar(
              key: _k('add-note'),
              video: video,
              onSave: (position, text) async {},
            ),
            if (!hideExtras)
              SafeArea(
                key: _k('mark'),
                top: false,
                child: const Text('Mark complete'),
              ),
          ],
        ),
      ),
    );
  }
}

void main() {
  final video = ValueNotifier(
    const VideoPlayerValue(duration: Duration(minutes: 1)),
  );

  /// Focuses the note field, types, then removes the title/button the way
  /// the screen does when the keyboard opens. Returns the field's text and
  /// whether it still has focus afterwards.
  Future<({String text, bool focused})> typeThenHideExtras(
    WidgetTester tester, {
    required bool useKeys,
  }) async {
    await tester
        .pumpWidget(_Host(hideExtras: false, useKeys: useKeys, video: video));

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'my note');
    await tester.pump();

    // The keyboard "opens": title and Mark complete are removed.
    await tester
        .pumpWidget(_Host(hideExtras: true, useKeys: useKeys, video: video));
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    final editable = tester.state<EditableTextState>(find.byType(EditableText));
    return (
      text: field.controller!.text,
      focused: editable.widget.focusNode.hasFocus,
    );
  }

  testWidgets(
      'with keys, the note field keeps its text and focus when the '
      'title and button disappear', (tester) async {
    final result = await typeThenHideExtras(tester, useKeys: true);

    expect(result.text, 'my note');
    expect(result.focused, isTrue);
  });

  testWidgets(
      'without keys, the field is rebuilt and loses its text and '
      'focus (the bug this fixes)', (tester) async {
    final result = await typeThenHideExtras(tester, useKeys: false);

    expect(result.text, isEmpty);
    expect(result.focused, isFalse);
  });
}
