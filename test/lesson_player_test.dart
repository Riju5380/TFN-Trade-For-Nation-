import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/courses/lesson_player_logic.dart';
import 'package:tfn/features/courses/models/course_content_args.dart';
import 'package:tfn/features/courses/models/course_model.dart';
import 'package:tfn/features/courses/widgets/lesson_video_panel.dart';
import 'package:tfn/features/streak/models/study_data.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_courses.dart';
import 'helpers/fake_notes.dart';

/// Tests for the lesson player's logic and the panel under the video (notes
/// and lessons). The video itself needs the platform player, so it is not
/// pumped here.
void main() {
  group('speed labels', () {
    test('chip and menu labels', () {
      expect(speedChipLabel(1.0), '1x');
      expect(speedChipLabel(0.75), '0.75x');
      expect(speedChipLabel(2.0), '2x');
      expect(speedMenuLabel(1.0), 'Normal');
      expect(speedMenuLabel(0.5), '0.5x');
      expect(speedMenuLabel(2.0), '2.0x');
      expect(kPlaybackSpeeds, contains(1.25));
    });
  });

  group('watermarkLabel', () {
    test('name plus the last three phone digits, masked', () {
      expect(watermarkLabel('Archisman Saha', '+918670900427'),
          'Archisman Saha · ••••427');
    });
    test('copes with missing parts', () {
      expect(watermarkLabel('Priya', null), 'Priya');
      expect(watermarkLabel(null, '+91 98765 43210'), '••••210');
      expect(watermarkLabel(null, null), '');
      expect(watermarkLabel('  ', '12'), '');
    });
  });

  group('lessonsInModule', () {
    ModuleContent content(int id,
            {bool locked = false, String? url, String? doc, String? notes}) =>
        ModuleContent(
          id: id,
          title: 'L$id',
          contentType: 'x',
          order: id,
          locked: locked,
          externalUrl: url,
          documentUrl: doc,
          notes: notes,
        );

    test('keeps unlocked videos, links and documents only, in order', () {
      final module = CourseModule(
        id: 1,
        title: 'M',
        order: 1,
        isCompleted: false,
        contents: [
          content(1, url: 'https://v'),
          content(2, doc: 'https://d'),
          content(3, notes: 'text'),
          content(4, locked: true, url: 'https://v'),
          content(5),
        ],
      );
      expect(lessonsInModule(module).map((c) => c.id), [1, 2]);
    });
  });

  group('saved lesson positions', () {
    test('round-trip through the study data, ignoring bad entries', () {
      final data = StudyData(positions: {
        StudyData.videoKey(45): 125,
        StudyData.documentKey(46): 4,
      });
      final copy = StudyData.decode(data.encode());
      expect(copy.positions[StudyData.videoKey(45)], 125);
      expect(copy.positions[StudyData.documentKey(46)], 4);
      expect(StudyData.decode('{"positions":{"v1":-3,"v2":"x"}}').positions,
          isEmpty);
    });
  });

  group('LessonVideoPanel', () {
    final args = CourseContentArgs(
      url: 'https://example.com/v.m3u8',
      title: 'Welcome video',
      courseId: testPurchasedCourse.id,
      moduleId: testPurchasedCourseDetail.modules.first.id,
      contentId: 99,
    );

    Future<ValueNotifier<int>> pump(
      WidgetTester tester, {
      FakeNotesStorage? notes,
      void Function(int)? onSeek,
    }) async {
      final position = ValueNotifier<int>(18);
      addTearDown(position.dispose);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...coursesOverrides(),
          ...notesOverrides(storage: notes),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LessonVideoPanel(
              args: args,
              positionSeconds: position,
              onSeek: onSeek ?? (_) {},
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      return position;
    }

    testWidgets('shows the lesson title, empty notes hint and note box',
        (tester) async {
      await pump(tester);
      expect(find.text('Welcome video'), findsOneWidget);
      expect(find.text('Notes'), findsOneWidget);
      expect(find.text('Lessons'), findsOneWidget);
      expect(
        find.text('No notes yet. Type below to save a note at the moment you '
            'are watching.'),
        findsOneWidget,
      );
      expect(find.text('Add a note at 0:18'), findsOneWidget);
    });

    testWidgets('saves a note at the current time, and tapping it seeks',
        (tester) async {
      int? sought;
      final position = await pump(tester, onSeek: (s) => sought = s);

      await tester.enterText(find.byType(TextField), 'risk first');
      await tester.tap(find.byTooltip('Save note'));
      await tester.pumpAndSettle();

      // The note is listed with its time chip, and the box is cleared.
      expect(find.text('0:18'), findsOneWidget);
      expect(find.text('risk first'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty);

      // The hint follows the video position.
      position.value = 65;
      await tester.pump();
      expect(find.text('Add a note at 1:05'), findsOneWidget);

      // Tapping the note asks the screen to seek there.
      await tester.tap(find.text('risk first'));
      expect(sought, 18);

      // Delete removes it.
      await tester.tap(find.byTooltip('Delete note'));
      await tester.pumpAndSettle();
      expect(find.text('risk first'), findsNothing);
    });

    testWidgets('ignores an empty note', (tester) async {
      await pump(tester);
      await tester.tap(find.byTooltip('Save note'));
      await tester.pumpAndSettle();
      // Nothing was saved: still the empty-notes hint, no note card.
      expect(find.byTooltip('Delete note'), findsNothing);
      expect(find.textContaining('No notes yet'), findsOneWidget);
    });

    testWidgets('Lessons tab lists the module lessons', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Lessons'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome video'), findsWidgets);
    });
  });
}
