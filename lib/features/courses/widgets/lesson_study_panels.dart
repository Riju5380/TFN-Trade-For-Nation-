import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/course_model.dart';
import '../models/lesson_note_model.dart';

/// One playable video lesson in a course, with the module it belongs to.
///
/// Used to build the "Lessons" list and to find the next lesson for
/// autoplay.
class LessonEntry {
  /// The module this lesson sits in.
  final CourseModule module;

  /// The video content item.
  final ModuleContent content;

  /// Constructs a [LessonEntry].
  const LessonEntry({required this.module, required this.content});
}

/// Lists the student's notes for this lesson, each tappable to jump to that
/// moment, with a delete button.
class LessonNotesPanel extends StatelessWidget {
  /// The notes to show, in video order.
  final List<LessonNote> notes;

  /// Called with a note's position when it is tapped.
  final ValueChanged<Duration> onSeek;

  /// Called with a note's id when its delete button is tapped.
  final ValueChanged<String> onDelete;

  /// Constructs a [LessonNotesPanel].
  const LessonNotesPanel({
    super.key,
    required this.notes,
    required this.onSeek,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (notes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No notes yet. Type below to save a note at the moment you are '
            'watching.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      itemCount: notes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final note = notes[index];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onSeek(note.position),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(note.text, style: theme.textTheme.bodyMedium),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete note',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => onDelete(note.id),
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

/// Lists every video lesson in the course so the student can jump to
/// another one; the one playing is highlighted.
class LessonListPanel extends StatelessWidget {
  /// All video lessons in the course, in order.
  final List<LessonEntry> lessons;

  /// The content id of the lesson currently playing.
  final int currentContentId;

  /// Called with the lesson the student tapped.
  final ValueChanged<LessonEntry> onOpen;

  /// Constructs a [LessonListPanel].
  const LessonListPanel({
    super.key,
    required this.lessons,
    required this.currentContentId,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (lessons.isEmpty) {
      return Center(
        child:
            Text('No other lessons to show.', style: theme.textTheme.bodySmall),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      itemCount: lessons.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final lesson = lessons[index];
        final isCurrent = lesson.content.id == currentContentId;

        return Card(
          color: isCurrent ? colors.primaryContainer : null,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: isCurrent ? null : () => onOpen(lesson),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    isCurrent
                        ? Icons.equalizer_rounded
                        : Icons.play_circle_outline_rounded,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lesson.content.title,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lesson.module.title,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (isCurrent)
                    Text(
                      'Playing',
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: colors.primary),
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

/// The text field + "+" button under the video that saves a note at the
/// moment being watched.
///
/// Reads the current position from [video] (so the hint always says e.g.
/// "Add a note at 0:25") and hands the typed text to [onSave]. Saving works
/// from the "+" button or the keyboard's Done key; blank text is ignored.
/// Takes a [ValueListenable] rather than a controller so it can be tested
/// without a real video.
class LessonAddNoteBar extends StatefulWidget {
  /// The player's value, used for the current position.
  final ValueListenable<VideoPlayerValue> video;

  /// Called with the video position and the typed text when saving.
  final Future<void> Function(Duration position, String text) onSave;

  /// Constructs a [LessonAddNoteBar].
  const LessonAddNoteBar({
    super.key,
    required this.video,
    required this.onSave,
  });

  @override
  State<LessonAddNoteBar> createState() => _LessonAddNoteBarState();
}

class _LessonAddNoteBarState extends State<LessonAddNoteBar> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Saves the typed note at the current position, then clears the field and
  /// closes the keyboard. Does nothing for blank text.
  Future<void> _save() async {
    final text = _text.text;
    if (text.trim().isEmpty) return;
    await widget.onSave(widget.video.value.position, text);
    _text.clear();
    if (mounted) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        children: [
          Expanded(
            // Rebuilds as the video plays so the hint shows the live time.
            // The controller is long-lived, so typing is not disturbed.
            child: ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: widget.video,
              builder: (context, value, _) => TextField(
                controller: _text,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  hintText: 'Add a note at ${formatClock(value.position)}',
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filled(
            tooltip: 'Save note',
            style: IconButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              minimumSize: const Size(52, 52),
            ),
            onPressed: _save,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
