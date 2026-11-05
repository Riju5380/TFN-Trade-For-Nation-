import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';
import 'package:tfn/features/courses/widgets/lesson_study_panels.dart';

/// Builds a [VideoPlayerValue] sitting at [position], without a real video.
VideoPlayerValue _at(Duration position) => VideoPlayerValue(
      duration: const Duration(minutes: 1),
      position: position,
    );

void main() {
  testWidgets('typing a note and tapping + saves it at the current time',
      (tester) async {
    final video = ValueNotifier(_at(const Duration(seconds: 25)));
    final saved = <(Duration, String)>[];

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LessonAddNoteBar(
          video: video,
          onSave: (position, text) async => saved.add((position, text)),
        ),
      ),
    ));

    // The hint shows the live position.
    expect(find.text('Add a note at 0:25'), findsOneWidget);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Entry confirmed by volume');
    await tester.tap(find.byTooltip('Save note'));
    await tester.pumpAndSettle();

    expect(saved.single.$1, const Duration(seconds: 25));
    expect(saved.single.$2, 'Entry confirmed by volume');
    // The field is cleared after saving.
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty);
  });

  testWidgets('the keyboard Done key saves too, and the hint follows playback',
      (tester) async {
    final video = ValueNotifier(_at(const Duration(seconds: 5)));
    final saved = <String>[];

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LessonAddNoteBar(
          video: video,
          onSave: (position, text) async => saved.add(text),
        ),
      ),
    ));

    video.value = _at(const Duration(minutes: 1, seconds: 2));
    await tester.pump();
    expect(find.text('Add a note at 1:02'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Remember theta');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(saved, ['Remember theta']);
  });

  testWidgets('blank text is not saved', (tester) async {
    final video = ValueNotifier(_at(Duration.zero));
    var calls = 0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LessonAddNoteBar(
          video: video,
          onSave: (position, text) async => calls++,
        ),
      ),
    ));

    await tester.enterText(find.byType(TextField), '    ');
    await tester.tap(find.byTooltip('Save note'));
    await tester.pumpAndSettle();

    expect(calls, 0);
  });
}
