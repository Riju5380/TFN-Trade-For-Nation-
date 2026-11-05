import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/app_text_field.dart';
import '../models/lesson_note_model.dart';
import '../models/lesson_ref_model.dart';
import '../providers/lesson_study_provider.dart';
import '../providers/my_notes_provider.dart';
import '../utils/lesson_launcher.dart';

/// Every note the student has taken, across all lessons, in one place.
///
/// Notes are grouped by course and lesson, can be searched, jump back to the
/// exact moment in the video when tapped, can be deleted, and can all be
/// copied as plain text to share or keep. Notes are stored on this phone
/// only (the backend has no notes API), so this is not synced across devices.
class MyNotesScreen extends ConsumerStatefulWidget {
  /// Constructs a [MyNotesScreen].
  const MyNotesScreen({super.key});

  @override
  ConsumerState<MyNotesScreen> createState() => _MyNotesScreenState();
}

class _MyNotesScreenState extends ConsumerState<MyNotesScreen> {
  String _query = '';

  /// Keeps only the notes containing [_query] (case-insensitive), and drops
  /// lessons left with none. A query matching a lesson or course title keeps
  /// all of that lesson's notes.
  List<NoteGroup> _filter(List<NoteGroup> groups) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return groups;
    final result = <NoteGroup>[];
    for (final group in groups) {
      final titleMatches = group.lesson.lessonTitle.toLowerCase().contains(q) ||
          group.lesson.courseTitle.toLowerCase().contains(q);
      final notes = titleMatches
          ? group.notes
          : group.notes.where((n) => n.text.toLowerCase().contains(q)).toList();
      if (notes.isNotEmpty) {
        result.add(NoteGroup(lesson: group.lesson, notes: notes));
      }
    }
    return result;
  }

  /// All notes as plain text, one lesson per block, ready to paste anywhere.
  String _asText(List<NoteGroup> groups) {
    final buffer = StringBuffer();
    String? course;
    for (final group in groups) {
      if (group.lesson.courseTitle != course) {
        course = group.lesson.courseTitle;
        buffer.writeln(course.isEmpty ? 'Notes' : course);
        buffer.writeln();
      }
      buffer.writeln(group.lesson.lessonTitle);
      for (final note in group.notes) {
        buffer.writeln('  [${note.timeLabel}] ${note.text}');
      }
      buffer.writeln();
    }
    return buffer.toString().trimRight();
  }

  Future<void> _copyAll(List<NoteGroup> groups) async {
    await Clipboard.setData(ClipboardData(text: _asText(groups)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All notes copied to the clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(myNotesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Notes'),
        actions: [
          IconButton(
            tooltip: 'Copy all notes',
            icon: const Icon(Icons.copy_all_rounded),
            onPressed: notes.maybeWhen(
              data: (groups) => groups.isEmpty ? null : () => _copyAll(groups),
              orElse: () => null,
            ),
          ),
        ],
      ),
      body: notes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const AppInlineMessage(
          message: 'Could not load your notes.',
          icon: Icons.error_outline_rounded,
        ),
        data: (groups) {
          if (groups.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'No notes yet. While watching a lesson, type a note under '
                  'the video and it will be saved here.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            );
          }

          final visible = _filter(groups);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: AppTextField(
                  hintText: 'Search your notes',
                  onChanged: (value) => setState(() => _query = value),
                  suffixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              Expanded(
                child: visible.isEmpty
                    ? Center(
                        child: Text('No notes match "$_query".',
                            style: theme.textTheme.bodySmall),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: visible.length,
                        itemBuilder: (context, index) => _LessonNotesCard(
                          group: visible[index],
                          // A course heading above the first lesson of each
                          // course.
                          showCourse: index == 0 ||
                              visible[index - 1].lesson.courseId !=
                                  visible[index].lesson.courseId,
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One lesson's notes: an optional course heading, the lesson title, and a
/// tappable, deletable row per note.
class _LessonNotesCard extends ConsumerWidget {
  final NoteGroup group;
  final bool showCourse;

  const _LessonNotesCard({required this.group, required this.showCourse});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lesson = group.lesson;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showCourse && lesson.courseTitle.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(
              lesson.courseTitle.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(lesson.lessonTitle,
                      style: theme.textTheme.titleSmall),
                ),
                for (final note in group.notes)
                  InkWell(
                    onTap: () => openLessonVideo(
                      context,
                      ref,
                      courseId: lesson.courseId,
                      contentId: lesson.contentId,
                      startAt: note.position,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _TimeChip(note: note),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(note.text,
                                  style: theme.textTheme.bodyMedium),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete note',
                            icon: const Icon(Icons.close_rounded, size: 20),
                            onPressed: () => ref
                                .read(lessonNotesProvider(lesson.contentId)
                                    .notifier)
                                .remove(note.id),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The saffron `6:32` chip showing where in the video a note was taken.
class _TimeChip extends StatelessWidget {
  final LessonNote note;

  const _TimeChip({required this.note});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        note.timeLabel,
        style: theme.textTheme.labelMedium?.copyWith(
          color: colors.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
