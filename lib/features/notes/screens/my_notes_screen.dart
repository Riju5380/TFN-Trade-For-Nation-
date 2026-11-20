/// My Notes — every note the user saved while studying, in one place.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../../../core/widgets/tfn_search_field.dart';
import '../models/note.dart';
import '../providers/notes_provider.dart';

/// Lists the saved lesson notes, grouped by course and then by lesson, with a
/// search box and a delete (x) button on each note.
///
/// A "copy all" button in the title row puts every note on the clipboard as
/// plain text, so notes can be pasted into another app. Notes are stored on
/// this phone only.
class MyNotesScreen extends ConsumerStatefulWidget {
  /// Constructs a [MyNotesScreen].
  const MyNotesScreen({super.key});

  @override
  ConsumerState<MyNotesScreen> createState() => _MyNotesScreenState();
}

class _MyNotesScreenState extends ConsumerState<MyNotesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Builds the plain-text export of [groups]: course, lesson, then each
  /// note on its own line with its time or page.
  String _exportText(List<NotesCourseGroup> groups) {
    final buffer = StringBuffer();
    for (final group in groups) {
      buffer.writeln(group.courseTitle);
      group.lessons.forEach((lesson, notes) {
        buffer.writeln('  $lesson');
        for (final note in notes) {
          buffer.writeln('    [${note.positionLabel}] ${note.text}');
        }
      });
      buffer.writeln();
    }
    return buffer.toString().trim();
  }

  /// Copies every note to the clipboard and confirms with a snackbar.
  Future<void> _copyAll(List<NotesCourseGroup> groups) async {
    await Clipboard.setData(ClipboardData(text: _exportText(groups)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All notes copied to the clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(notesProvider).notes;
    final allGroups = groupNotes(notes, '');
    final groups = groupNotes(notes, _query);

    return Scaffold(
      appBar: TfnAppBar(
        pageTitle: 'My Notes',
        pageActions: [
          if (notes.isNotEmpty)
            IconButton(
              tooltip: 'Copy all notes',
              icon: const Icon(Icons.copy_all_rounded),
              onPressed: () => _copyAll(allGroups),
            ),
        ],
      ),
      body: notes.isEmpty
          ? const TfnEmptyState(
              icon: Icons.sticky_note_2_outlined,
              title: 'No notes yet',
              message: 'Notes you save while watching a lesson or reading a '
                  'document will show up here.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                TfnSearchField(
                  controller: _searchController,
                  hint: 'Search your notes',
                  onChanged: (value) => setState(() => _query = value),
                  onCleared: () => setState(() => _query = ''),
                ),
                const SizedBox(height: 18),
                if (groups.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Center(
                      child: Text(
                        'No notes match "$_query".',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ),
                  ),
                for (final group in groups) _CourseGroup(group: group),
              ],
            ),
    );
  }
}

/// One course heading followed by a card per lesson that has notes.
class _CourseGroup extends StatelessWidget {
  final NotesCourseGroup group;

  const _CourseGroup({required this.group});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
          child: Text(
            group.courseTitle.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppTheme.goldFor(context),
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
        ),
        for (final entry in group.lessons.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 8, 8),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () => context.push('/courses/${group.courseId}'),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10, bottom: 8),
                      child:
                          Text(entry.key, style: theme.textTheme.titleMedium),
                    ),
                  ),
                  for (final note in entry.value) _NoteRow(note: note),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// One note: its time/page chip, its text, and a delete button.
class _NoteRow extends ConsumerWidget {
  final Note note;

  const _NoteRow({required this.note});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Text(
              note.positionLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onTertiaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(note.text, style: theme.textTheme.bodyLarge),
            ),
          ),
          IconButton(
            tooltip: 'Delete note',
            icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
            onPressed: () => ref.read(notesProvider.notifier).delete(note.id),
          ),
        ],
      ),
    );
  }
}
