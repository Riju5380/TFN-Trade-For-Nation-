import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tfn_pill_chip.dart';
import '../../../core/widgets/tfn_premium_badge.dart';
import '../../notes/models/note.dart';
import '../../notes/providers/notes_provider.dart';
import '../lesson_player_logic.dart';
import '../models/course_content_args.dart';
import '../models/course_model.dart';
import '../providers/course_detail_provider.dart';
import 'mark_module_complete_button.dart';
import 'module_content_tile.dart';

/// Everything under the video: the PREMIUM badge and lesson title, the
/// Notes | Lessons tabs, the note box, and the "Mark module complete"
/// button.
///
/// **Notes** shows this lesson's notes (tap one to jump the video there, x to
/// delete) and a box that saves a note at the video's current time. **Lessons**
/// lists the module's lessons; tapping another one switches to it. Notes are
/// stored on the phone only (see `features/notes/`).
class LessonVideoPanel extends ConsumerStatefulWidget {
  /// The lesson being played (its course, module and title).
  final CourseContentArgs args;

  /// The video's current position in whole seconds, updated as it plays. Read
  /// when a note is saved, and shown in the note box's hint.
  final ValueListenable<int> positionSeconds;

  /// Called with a number of seconds when the learner taps a saved note, so
  /// the screen can seek the video there.
  final ValueChanged<int> onSeek;

  /// Constructs a [LessonVideoPanel].
  const LessonVideoPanel({
    super.key,
    required this.args,
    required this.positionSeconds,
    required this.onSeek,
  });

  @override
  ConsumerState<LessonVideoPanel> createState() => _LessonVideoPanelState();
}

class _LessonVideoPanelState extends ConsumerState<LessonVideoPanel> {
  final TextEditingController _noteController = TextEditingController();

  /// 0 = Notes, 1 = Lessons.
  int _tab = 0;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  /// Saves the typed text as a note at the video's current second.
  void _saveNote() {
    final text = _noteController.text.trim();
    final courseId = widget.args.courseId;
    if (text.isEmpty || courseId == null) return;

    final courseTitle =
        ref.read(courseDetailProvider(courseId)).course?.title ?? 'Course';
    ref.read(notesProvider.notifier).add(Note(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          kind: NoteKind.video,
          courseId: courseId,
          courseTitle: courseTitle,
          lessonTitle: widget.args.title,
          position: widget.positionSeconds.value,
          text: text,
          createdAt: DateTime.now(),
        ));
    _noteController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final courseId = widget.args.courseId;
    final moduleId = widget.args.moduleId;
    final course = courseId == null
        ? null
        : ref.watch(courseDetailProvider(courseId)).course;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (course != null && !course.isFree) ...[
                const TfnPremiumBadge(compact: true),
                const SizedBox(height: 10),
              ],
              Text(widget.args.title, style: theme.textTheme.titleLarge),
              if (courseId != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    TfnPillChip(
                      label: 'Notes',
                      selected: _tab == 0,
                      onTap: () => setState(() => _tab = 0),
                    ),
                    const SizedBox(width: 10),
                    TfnPillChip(
                      label: 'Lessons',
                      selected: _tab == 1,
                      onTap: () => setState(() => _tab = 1),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: courseId == null
              ? const SizedBox.shrink()
              : (_tab == 0
                  ? _NotesTab(
                      args: widget.args,
                      onSeek: widget.onSeek,
                    )
                  : _LessonsTab(
                      args: widget.args,
                      course: course,
                    )),
        ),
        if (courseId != null && _tab == 0)
          _NoteInput(
            controller: _noteController,
            positionSeconds: widget.positionSeconds,
            onSave: _saveNote,
          ),
        if (courseId != null && moduleId != null && !keyboardOpen)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              // The button stays disabled until every playable item in the
              // module has been consumed (see `allContentConsumed`).
              child: SizedBox(
                width: double.infinity,
                child: MarkModuleCompleteButton(
                    courseId: courseId, moduleId: moduleId),
              ),
            ),
          ),
      ],
    );
  }
}

/// The note text box with its green "+" button. The hint reads "Add a note at
/// 0:18" and follows the video's position.
class _NoteInput extends StatelessWidget {
  final TextEditingController controller;
  final ValueListenable<int> positionSeconds;
  final VoidCallback onSave;

  const _NoteInput({
    required this.controller,
    required this.positionSeconds,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: positionSeconds,
              builder: (context, seconds, _) => TextField(
                controller: controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onSave(),
                decoration: InputDecoration(
                  hintText: 'Add a note at ${formatNoteTimestamp(seconds)}',
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Tooltip(
            message: 'Save note',
            child: Material(
              color: scheme.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onSave,
                child: SizedBox(
                  width: 58,
                  height: 58,
                  child: Icon(Icons.add_rounded,
                      size: 30, color: scheme.onPrimary),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Notes tab: this lesson's saved notes, or a hint when there are none.
class _NotesTab extends ConsumerWidget {
  final CourseContentArgs args;
  final ValueChanged<int> onSeek;

  const _NotesTab({required this.args, required this.onSeek});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notes = [
      for (final n in ref.watch(notesProvider).notes)
        if (n.courseId == args.courseId && n.lessonTitle == args.title) n,
    ]..sort((a, b) => a.position.compareTo(b.position));

    if (notes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Text(
            'No notes yet. Type below to save a note at the moment you are '
            'watching.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      itemCount: notes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _NoteCard(
        note: notes[index],
        onTap: () => onSeek(notes[index].position),
      ),
    );
  }
}

/// One saved note: its time chip, the text, and a delete button. Tapping the
/// card jumps the video to the note's time.
class _NoteCard extends ConsumerWidget {
  final Note note;
  final VoidCallback onTap;

  const _NoteCard({required this.note, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Text(note.text, style: theme.textTheme.bodyLarge),
                ),
              ),
              IconButton(
                tooltip: 'Delete note',
                icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
                onPressed: () =>
                    ref.read(notesProvider.notifier).delete(note.id),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Lessons tab: the module's lessons; the playing one is highlighted,
/// the others switch the player to that lesson when tapped.
class _LessonsTab extends ConsumerWidget {
  final CourseContentArgs args;
  final Course? course;

  const _LessonsTab({required this.args, required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    CourseModule? module;
    for (final m in course?.modules ?? const <CourseModule>[]) {
      if (m.id == args.moduleId) module = m;
    }
    final lessons =
        module == null ? <ModuleContent>[] : lessonsInModule(module);

    if (module == null || lessons.isEmpty) {
      return Center(
        child: Text(
          'No other lessons in this module.',
          style: theme.textTheme.bodyLarge
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      itemCount: lessons.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final lesson = lessons[index];
        final isCurrent = lesson.id == args.contentId;
        final isDocument = lesson.payloadKind == ContentPayloadKind.document;

        return Material(
          color: isCurrent
              ? scheme.primaryContainer.withValues(alpha: 0.55)
              : scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: isCurrent ? scheme.primary : scheme.outlineVariant,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: isCurrent
                ? null
                : () => openModuleContent(
                      context,
                      ref,
                      args.courseId!,
                      module!.id,
                      lesson,
                      replace: true,
                    ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    isCurrent
                        ? Icons.equalizer_rounded
                        : (isDocument
                            ? Icons.description_outlined
                            : Icons.play_circle_outline_rounded),
                    size: 28,
                    color: isCurrent ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lesson.title, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          module!.title,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  if (isCurrent)
                    Text(
                      'Playing',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
