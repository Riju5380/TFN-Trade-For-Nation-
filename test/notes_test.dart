import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/notes/models/note.dart';
import 'package:tfn/features/notes/providers/notes_provider.dart';
import 'package:tfn/features/notes/screens/my_notes_screen.dart';
import 'helpers/fake_notes.dart';

/// Tests for lesson notes: the timestamp format, grouping/searching, the
/// state holder, and the My Notes screen.
void main() {
  group('formatNoteTimestamp', () {
    test('formats minutes and seconds, and hours when needed', () {
      expect(formatNoteTimestamp(3), '0:03');
      expect(formatNoteTimestamp(125), '2:05');
      expect(formatNoteTimestamp(3725), '1:02:05');
      expect(formatNoteTimestamp(-4), '0:00');
    });
  });

  group('Note storage format', () {
    test('round-trips through JSON, and rejects malformed entries', () {
      final note = testNote(kind: NoteKind.document, position: 4);
      final copy = Note.fromJson(note.toJson());
      expect(copy?.text, note.text);
      expect(copy?.kind, NoteKind.document);
      expect(copy?.positionLabel, 'Page 4');
      expect(Note.fromJson({'id': 'x'}), isNull);
      expect(Note.fromJson('nope'), isNull);
    });
  });

  group('groupNotes', () {
    final notes = [
      testNote(
          id: 'a',
          courseId: 1,
          courseTitle: 'Course A',
          lessonTitle: 'L1',
          position: 30,
          text: 'second',
          createdAt: DateTime(2026, 11, 1)),
      testNote(
          id: 'b',
          courseId: 1,
          courseTitle: 'Course A',
          lessonTitle: 'L1',
          position: 5,
          text: 'first',
          createdAt: DateTime(2026, 11, 2)),
      testNote(
          id: 'c',
          courseId: 2,
          courseTitle: 'Course B',
          lessonTitle: 'L9',
          position: 1,
          text: 'other course',
          createdAt: DateTime(2026, 11, 10)),
    ];

    test('groups by course then lesson, newest course first, by position', () {
      final groups = groupNotes(notes, '');
      expect(groups.map((g) => g.courseTitle), ['Course B', 'Course A']);
      final lesson = groups.last.lessons['L1']!;
      expect(lesson.map((n) => n.text), ['first', 'second']);
    });

    test('search matches note text, lesson and course titles', () {
      expect(groupNotes(notes, 'OTHER').single.courseTitle, 'Course B');
      expect(groupNotes(notes, 'l9').single.courseId, 2);
      expect(groupNotes(notes, 'course a').single.lessons['L1'], hasLength(2));
      expect(groupNotes(notes, 'zzz'), isEmpty);
    });
  });

  group('NotesNotifier', () {
    test('loads saved notes, adds and deletes, and persists', () async {
      final storage = FakeNotesStorage([testNote(id: 'old')]);
      final container =
          ProviderContainer(overrides: notesOverrides(storage: storage));
      addTearDown(container.dispose);

      container.read(notesProvider); // start loading
      await Future<void>.delayed(Duration.zero);
      expect(container.read(notesProvider).notes.map((n) => n.id), ['old']);
      expect(container.read(notesCountProvider), 1);

      container.read(notesProvider.notifier).add(testNote(id: 'new'));
      expect(container.read(notesCountProvider), 2);
      expect(storage.notes.map((n) => n.id), ['old', 'new']);

      container.read(notesProvider.notifier).delete('old');
      expect(container.read(notesProvider).notes.map((n) => n.id), ['new']);
      expect(storage.notes.map((n) => n.id), ['new']);
    });
  });

  group('MyNotesScreen', () {
    Future<void> pump(WidgetTester tester, FakeNotesStorage storage) async {
      await tester.pumpWidget(ProviderScope(
        overrides: notesOverrides(storage: storage),
        child: const MaterialApp(home: MyNotesScreen()),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('shows an empty state when there are no notes', (tester) async {
      await pump(tester, FakeNotesStorage());
      expect(find.text('No notes yet'), findsOneWidget);
      expect(find.byTooltip('Copy all notes'), findsNothing);
    });

    testWidgets('lists notes under course and lesson, searches and deletes',
        (tester) async {
      await pump(
        tester,
        FakeNotesStorage([
          testNote(id: 'a', text: 'hii', position: 3),
          testNote(id: 'b', text: 'o my god', position: 7),
        ]),
      );

      // Course heading is upper-case; the lesson title and both notes show.
      expect(find.text('EQUITY TRADING FUNDAMENTALS'), findsOneWidget);
      expect(find.text('Welcome video'), findsOneWidget);
      expect(find.text('0:03'), findsOneWidget);
      expect(find.text('hii'), findsOneWidget);
      expect(find.text('0:07'), findsOneWidget);
      expect(find.text('o my god'), findsOneWidget);

      // Search narrows the list, and a miss shows a message.
      await tester.enterText(find.byType(TextField), 'hii');
      await tester.pumpAndSettle();
      // Two matches: the note itself and the text typed in the search box.
      expect(find.text('hii'), findsNWidgets(2));
      expect(find.text('o my god'), findsNothing);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No notes match "zzz".'), findsOneWidget);

      // Clear the search, then delete one note.
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete note').first);
      await tester.pumpAndSettle();
      expect(find.text('hii'), findsNothing);
      expect(find.text('o my god'), findsOneWidget);
    });
  });
}
