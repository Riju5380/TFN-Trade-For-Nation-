import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/theme/app_theme.dart';
import 'package:tfn/features/courses/models/course_model.dart';
import 'package:tfn/features/courses/providers/my_rating_provider.dart';
import 'package:tfn/features/courses/utils/lesson_launcher.dart';
import 'package:tfn/features/courses/widgets/course_progress_card.dart';
import 'package:tfn/features/courses/widgets/course_rating_card.dart';
import 'package:tfn/features/courses/widgets/course_rating_summary.dart';
import 'package:tfn/features/courses/widgets/course_stat_tiles.dart';
import 'package:tfn/features/courses/widgets/module_section.dart';
import 'helpers/fake_study_storage.dart';

/// A ready, playable video content item.
ModuleContent _video(int id, String title) => ModuleContent(
      id: id,
      title: title,
      contentType: 'Video',
      order: id,
      locked: false,
      video: const ContentVideo(
        status: VideoStatus.ready,
        hlsUrl: 'https://example.com/v.m3u8',
        cookies: {'a': 'b'},
      ),
    );

/// A document-only content item (no video).
ModuleContent _doc(int id, String title) => ModuleContent(
      id: id,
      title: title,
      contentType: 'PDF',
      order: id,
      locked: false,
      documentUrl: 'https://example.com/d.pdf',
    );

CourseModule _module(int id, String title,
        {bool done = false, List<ModuleContent> contents = const []}) =>
    CourseModule(
      id: id,
      title: title,
      order: id,
      isCompleted: done,
      contents: contents,
    );

Course _course({
  bool hasAccess = true,
  double? average,
  int ratingCount = 0,
  String? duration,
  int students = 1240,
  double price = 4999,
  double? progress,
  List<CourseModule> modules = const [],
}) =>
    Course(
      id: 1,
      title: 'Trading in Stocks',
      slug: 'trading',
      description: '',
      price: price,
      isFree: price == 0,
      instructorName: 'TFN Group',
      ratingCount: ratingCount,
      studentCount: students,
      hasAccess: hasAccess,
      createdAt: DateTime(2026, 1, 1),
      averageRating: average,
      duration: duration,
      courseProgressPercent: progress,
      modules: modules,
    );

Widget _host(Widget child) => ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

void main() {
  group('CourseRatingSummary', () {
    testWidgets('shows the average, the count and the stars', (tester) async {
      await tester.pumpWidget(_host(CourseRatingSummary(
        course: _course(average: 4.6, ratingCount: 128),
      )));

      expect(find.text('4.6'), findsOneWidget);
      expect(find.text('Average of 128 ratings'), findsOneWidget);
      // 4.6 -> four full stars and a half star.
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));
      expect(find.byIcon(Icons.star_half_rounded), findsOneWidget);
    });

    testWidgets('says so when there are no ratings yet', (tester) async {
      await tester.pumpWidget(_host(CourseRatingSummary(course: _course())));

      expect(find.text('No ratings yet'), findsOneWidget);
      expect(find.text('–'), findsNothing); // no big number without ratings
      expect(find.byIcon(Icons.star_border_rounded), findsNWidgets(5));
    });

    testWidgets('a single rating is not pluralised', (tester) async {
      await tester.pumpWidget(_host(CourseRatingSummary(
        course: _course(average: 5, ratingCount: 1),
      )));

      expect(find.text('Average of 1 rating'), findsOneWidget);
    });

    testWidgets('explains that only buyers can rate, until the course is owned',
        (tester) async {
      await tester.pumpWidget(_host(CourseRatingSummary(
        course: _course(hasAccess: false, average: 4, ratingCount: 3),
      )));
      expect(find.text('Students who buy this course can rate it.'),
          findsOneWidget);

      await tester.pumpWidget(_host(CourseRatingSummary(
        course: _course(hasAccess: true, average: 4, ratingCount: 3),
      )));
      expect(
          find.text('Students who buy this course can rate it.'), findsNothing);
    });
  });

  group('CourseStatTiles', () {
    testWidgets('shows duration, students (with commas) and modules',
        (tester) async {
      await tester.pumpWidget(_host(CourseStatTiles(
        course: _course(
          duration: '6 weeks',
          students: 12400,
          modules: [_module(1, 'A'), _module(2, 'B')],
        ),
      )));

      expect(find.text('6 weeks'), findsOneWidget);
      expect(find.text('12,400'), findsOneWidget);
      expect(find.text('2 modules'), findsOneWidget);
    });

    testWidgets('leaves out a tile whose data is missing', (tester) async {
      await tester.pumpWidget(_host(CourseStatTiles(course: _course())));

      expect(find.text('Duration'), findsNothing); // no duration set
      expect(find.text('Curriculum'), findsNothing); // no modules loaded
      expect(find.text('Students'), findsOneWidget);
    });
  });

  group('nextLesson (what "Continue learning" opens)', () {
    test('is the FIRST lesson of the first unfinished class, a video here', () {
      final course = _course(modules: [
        _module(1, 'Class 1', done: true, contents: [_video(10, 'Done one')]),
        _module(2, 'Class 2',
            contents: [_video(21, 'First'), _doc(22, 'Notes')]),
        _module(3, 'Class 3', contents: [_video(30, 'Later')]),
      ]);

      final next = nextLesson(course)!;
      expect(next.module.id, 2);
      expect(next.content.id, 21);
    });

    test('is a DOCUMENT when the class starts with one (no skipping to video)',
        () {
      final course = _course(modules: [
        _module(1, 'Class 1',
            contents: [_doc(11, 'Reading'), _video(12, 'Then a video')]),
        _module(2, 'Class 2', contents: [_video(21, 'Later')]),
      ]);

      final next = nextLesson(course)!;
      expect(next.module.id, 1);
      expect(next.content.id, 11);
    });

    test('keeps pointing at the same class until it is ticked complete', () {
      ModuleContent? pick(bool firstDone) => nextLesson(_course(modules: [
            _module(1, 'Class 1', done: firstDone, contents: [_video(11, 'a')]),
            _module(2, 'Class 2', contents: [_doc(21, 'b')]),
          ]))?.content;

      // Watched or not, while Class 1 is not ticked it is always Class 1.
      expect(pick(false)?.id, 11);
      expect(pick(false)?.id, 11);
      // Once ticked, it moves on to the next class.
      expect(pick(true)?.id, 21);
    });

    test(
        'skips an item that cannot open (locked / processing) but never '
        'a whole class', () {
      const processing = ModuleContent(
        id: 31,
        title: 'Processing video',
        contentType: 'Video',
        order: 1,
        locked: false,
        video: ContentVideo(status: VideoStatus.processing),
      );
      final course = _course(modules: [
        _module(1, 'Class 1', contents: [processing, _doc(32, 'Readable')]),
        _module(2, 'Class 2', contents: [_video(41, 'Later')]),
      ]);

      expect(nextLesson(course)?.content.id, 32);
    });

    test('is null when all classes are complete', () {
      expect(
        nextLesson(_course(modules: [
          _module(1, 'A', done: true, contents: [_video(1, 'x')]),
        ])),
        isNull,
      );
    });

    test(
        'is null (not a later class) when the first unfinished class has '
        'nothing openable yet', () {
      const processing = ModuleContent(
        id: 51,
        title: 'Processing video',
        contentType: 'Video',
        order: 1,
        locked: false,
        video: ContentVideo(status: VideoStatus.processing),
      );
      final course = _course(modules: [
        _module(1, 'Class 1', contents: [processing]),
        _module(2, 'Class 2', contents: [_video(61, 'Later')]),
      ]);

      expect(nextLesson(course), isNull);
    });
  });

  group('CourseProgressCard', () {
    testWidgets('shows the percentage, class count and a Continue button',
        (tester) async {
      await tester.pumpWidget(_host(CourseProgressCard(
        course: _course(progress: 25, modules: [
          _module(1, 'Class 1', done: true, contents: [_video(1, 'one')]),
          _module(2, 'Class 2', contents: [_video(2, 'two')]),
          _module(3, 'Class 3'),
          _module(4, 'Class 4'),
        ]),
      )));

      expect(find.text('25%'), findsOneWidget);
      expect(
          find.text('1 of 4 classes complete · next: Class 2'), findsOneWidget);
      expect(find.text('Continue learning'), findsOneWidget);
    });

    testWidgets('a class that starts with a document still offers Continue',
        (tester) async {
      await tester.pumpWidget(_host(CourseProgressCard(
        course: _course(progress: 0, modules: [
          _module(1, 'Class 1', contents: [_doc(1, 'Reading')]),
        ]),
      )));

      expect(find.text('Continue learning'), findsOneWidget);
    });

    testWidgets('a finished course has no Continue button', (tester) async {
      await tester.pumpWidget(_host(CourseProgressCard(
        course: _course(progress: 100, modules: [
          _module(1, 'Class 1', done: true, contents: [_video(1, 'one')]),
        ]),
      )));

      expect(find.text('100%'), findsOneWidget);
      expect(find.text('1 of 1 classes complete'), findsOneWidget);
      expect(find.text('Continue learning'), findsNothing);
    });
  });

  group('ratingLabel', () {
    test('names each star count, and nothing for an out-of-range value', () {
      expect(
        [for (var i = 1; i <= 5; i++) ratingLabel(i)],
        ['Poor', 'Fair', 'Okay', 'Good', 'Excellent'],
      );
      expect(ratingLabel(0), '');
      expect(ratingLabel(6), '');
    });
  });

  group('MyRatingNotifier', () {
    test('saves and reloads the rating, per course', () async {
      final storage = FakeStudyStorage();
      final notifier = MyRatingNotifier(storage, 7);
      await notifier.save(4);
      expect(notifier.state, 4);

      final reloaded = MyRatingNotifier(storage, 7);
      await Future<void>.delayed(Duration.zero);
      expect(reloaded.state, 4);

      final other = MyRatingNotifier(storage, 8);
      await Future<void>.delayed(Duration.zero);
      expect(other.state, isNull);
    });

    test('ignores values outside 1 to 5, and corrupt saved data', () async {
      final storage = FakeStudyStorage()..data[myRatingKey(3)] = 'abc';
      final notifier = MyRatingNotifier(storage, 3);
      await Future<void>.delayed(Duration.zero);
      expect(notifier.state, isNull);

      await notifier.save(0);
      await notifier.save(6);
      expect(notifier.state, isNull);
    });
  });

  group('ModuleSection', () {
    testWidgets('an owned, finished class says "complete"', (tester) async {
      await tester.pumpWidget(_host(ModuleSection(
        module: _module(1, 'Class 1', done: true, contents: [_video(1, 'a')]),
        courseId: 1,
        hasAccess: true,
      )));

      expect(find.text('1 lesson · complete'), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget);
    });

    testWidgets(
        'a class of a course you do not own is locked, numbered and never '
        '"complete"', (tester) async {
      await tester.pumpWidget(_host(ModuleSection(
        module: _module(1, 'Class 1', done: true, contents: [_video(1, 'a')]),
        courseId: 1,
        hasAccess: false,
        number: 3,
      )));

      expect(find.text('1 lesson'), findsOneWidget);
      expect(find.textContaining('complete'), findsNothing);
      expect(find.text('3'), findsOneWidget); // the number badge
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);
    });
  });

  group('RatingStarsPicker', () {
    /// Pumps the picker in a card-width box (a 400dp phone minus padding).
    Future<List<int>> pumpPicker(WidgetTester tester, int selected) async {
      final picked = <int>[];
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 326,
              child: RatingStarsPicker(
                selected: selected,
                enabled: true,
                onPick: picked.add,
              ),
            ),
          ),
        ),
      ));
      return picked;
    }

    testWidgets('five stars plus the longest word fit a narrow card',
        (tester) async {
      await pumpPicker(tester, 5);

      expect(find.text('Excellent'), findsOneWidget);
      // A RenderFlex overflow would be reported as an exception here. (Before
      // the word was allowed to shrink, "Excellent" ran off the card.)
      expect(tester.takeException(), isNull);
    });

    testWidgets('tapping a star reports it, and the word follows the pick',
        (tester) async {
      final picked = await pumpPicker(tester, 0);
      expect(find.text('Excellent'), findsNothing);

      await tester.tap(find.byTooltip('Rate 4 stars'));
      expect(picked, [4]);

      await tester.tap(find.byTooltip('Rate 1 star'));
      expect(picked, [4, 1]);
    });

    testWidgets('stars up to the pick are filled', (tester) async {
      await pumpPicker(tester, 3);

      expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
      expect(find.byIcon(Icons.star_border_rounded), findsNWidgets(2));
      expect(find.text('Okay'), findsOneWidget);
    });
  });
}
