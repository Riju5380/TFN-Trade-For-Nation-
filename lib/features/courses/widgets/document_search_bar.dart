import 'package:flutter/material.dart';

/// The strip under the app bar while searching a document: how many matches
/// there are, which one is showing (and on which page), and previous/next
/// buttons to step through them.
///
/// It only displays state. The search itself runs in `PdfTextSearcher`, and
/// the parent passes in its results and the two step callbacks.
class DocumentSearchBar extends StatelessWidget {
  /// What the user has typed (trimmed). Empty = nothing searched yet.
  final String query;

  /// Whether a search is still running.
  final bool isSearching;

  /// Search progress from 0 to 1, if known.
  final double? progress;

  /// How many matches have been found so far.
  final int matchCount;

  /// 1-based position of the active match, or `null` if none.
  final int? currentMatch;

  /// The page (1-based) the active match is on, or `null` if none.
  final int? matchPage;

  /// Called to go to the previous match.
  final VoidCallback onPrevious;

  /// Called to go to the next match.
  final VoidCallback onNext;

  /// Constructs a [DocumentSearchBar].
  const DocumentSearchBar({
    super.key,
    required this.query,
    required this.isSearching,
    required this.progress,
    required this.matchCount,
    required this.currentMatch,
    required this.matchPage,
    required this.onPrevious,
    required this.onNext,
  });

  /// The status text for the current state.
  String get _status {
    if (query.isEmpty) return 'Type to search the document';
    if (matchCount > 0 && currentMatch != null) {
      final suffix = isSearching ? '+' : '';
      return 'Match $currentMatch of $matchCount$suffix'
          '${matchPage == null ? '' : ' · page $matchPage'}';
    }
    if (isSearching) {
      final percent = progress == null ? '' : ' ${(progress! * 100).round()}%';
      return 'Searching…$percent';
    }
    return 'No matches for "$query"';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canStep = matchCount > 1 || (matchCount == 1 && currentMatch == null);

    return Container(
      color: colors.surfaceContainerLow,
      padding: const EdgeInsets.fromLTRB(16, 2, 4, 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color:
                    matchCount > 0 ? colors.onSurface : colors.onSurfaceVariant,
                fontWeight: matchCount > 0 ? FontWeight.w600 : null,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Previous match',
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
            onPressed: canStep ? onPrevious : null,
          ),
          IconButton(
            tooltip: 'Next match',
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            onPressed: canStep ? onNext : null,
          ),
        ],
      ),
    );
  }
}
