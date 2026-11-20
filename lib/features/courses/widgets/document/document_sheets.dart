import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../documents/models/doc_highlight.dart';
import '../../../documents/providers/doc_marks_provider.dart';

/// Asks which colour to highlight the selected text with. Resolves to the
/// chosen colour, or `null` if the learner dismisses the sheet.
Future<HighlightColor?> showHighlightColorSheet(BuildContext context) {
  return showModalBottomSheet<HighlightColor>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) => const _HighlightColorSheet(),
  );
}

/// Asks the learner to type a note about [quote] (the selected text).
/// Resolves to the trimmed note, or `null` if cancelled or left empty.
Future<String?> showDocumentNoteSheet(BuildContext context, String quote) {
  return showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _NoteSheet(quote: quote),
  );
}

/// Opens the list of this document's highlights; tapping one jumps to its
/// page ([onGoToPage]) and closes the sheet.
Future<void> showHighlightsSheet(
  BuildContext context, {
  required int contentId,
  required ValueChanged<int> onGoToPage,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _HighlightsSheet(
      contentId: contentId,
      onGoToPage: onGoToPage,
    ),
  );
}

/// Four coloured dots, one per [HighlightColor].
class _HighlightColorSheet extends StatelessWidget {
  const _HighlightColorSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Highlight colour', style: theme.textTheme.titleLarge),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final color in HighlightColor.values)
                  Semantics(
                    button: true,
                    label: '${color.label} highlight',
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(color),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: color.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(color.label, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Text box for a note about the selected passage.
class _NoteSheet extends StatefulWidget {
  final String quote;

  const _NoteSheet({required this.quote});

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    Navigator.of(context).pop(text.isEmpty ? null : text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      // Lifts the sheet above the keyboard.
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add a note', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border(
                    left: BorderSide(color: scheme.primary, width: 4),
                  ),
                ),
                child: Text(
                  widget.quote,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                autofocus: true,
                minLines: 2,
                maxLines: 5,
                decoration:
                    const InputDecoration(hintText: 'Write your note here'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _save,
                  child: const Text('Save note'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The saved highlights of one document.
class _HighlightsSheet extends ConsumerWidget {
  final int contentId;
  final ValueChanged<int> onGoToPage;

  const _HighlightsSheet({required this.contentId, required this.onGoToPage});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final highlights = ref.watch(docMarksProvider).highlightsFor(contentId);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text('Highlights', style: theme.textTheme.titleLarge),
            ),
            if (highlights.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Text(
                  'No highlights yet. Select some text in the document and '
                  'choose Highlight.',
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 20),
                  itemCount: highlights.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final h = highlights[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.of(context).pop();
                        onGoToPage(h.page);
                      },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 6,
                              height: 54,
                              decoration: BoxDecoration(
                                color: h.color.color,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Page ${h.page}',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                              color: scheme.onSurfaceVariant)),
                                  const SizedBox(height: 4),
                                  Text(
                                    h.text,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete highlight',
                              icon: Icon(Icons.close_rounded,
                                  color: scheme.onSurfaceVariant),
                              onPressed: () => ref
                                  .read(docMarksProvider.notifier)
                                  .deleteHighlight(h.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
