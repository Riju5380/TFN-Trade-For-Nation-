import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/course_detail_provider.dart';
import '../providers/my_rating_provider.dart';

/// The word shown for a star pick: 1 Poor ... 5 Excellent.
String ratingLabel(int stars) {
  const labels = ['Poor', 'Fair', 'Okay', 'Good', 'Excellent'];
  return stars >= 1 && stars <= 5 ? labels[stars - 1] : '';
}

/// The card where a student who owns a course gives it a 1–5 star rating.
///
/// It has three looks, matching the approved design:
/// - **Not rated yet:** five empty stars and a greyed-out Submit button.
/// - **Picked, not submitted:** the stars up to the pick filled, its word
///   ("Good") and an active Submit button. Nothing is sent until Submit, so
///   the student can change their mind.
/// - **Rated:** "Thanks for rating!" with their stars and a "Change rating"
///   button. The API replaces the earlier rating when one is submitted again.
///
/// The API never returns a user's own rating, so the last one submitted is
/// remembered on this phone (`myRatingProvider`).
class CourseRatingCard extends ConsumerStatefulWidget {
  /// The course being rated.
  final int courseId;

  /// Constructs a [CourseRatingCard].
  const CourseRatingCard({super.key, required this.courseId});

  @override
  ConsumerState<CourseRatingCard> createState() => _CourseRatingCardState();
}

class _CourseRatingCardState extends ConsumerState<CourseRatingCard> {
  /// The star count picked but not yet submitted (0 = nothing picked).
  int _selected = 0;

  /// Whether the student pressed "Change rating" to rate again.
  bool _editing = false;

  /// Sends the picked rating, and remembers it if the server accepted it.
  Future<void> _submit() async {
    final stars = _selected;
    final notifier = ref.read(courseDetailProvider(widget.courseId).notifier);
    await notifier.rate(stars);
    if (!mounted) return;
    // `rate` reports a failure through `ratingError`; only a rating that was
    // really saved is remembered and shown as "Thanks for rating!".
    final failed =
        ref.read(courseDetailProvider(widget.courseId)).ratingError != null;
    if (failed) return;
    await ref.read(myRatingProvider(widget.courseId).notifier).save(stars);
    if (!mounted) return;
    setState(() {
      _editing = false;
      _selected = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final detail = ref.watch(courseDetailProvider(widget.courseId));
    final saved = ref.watch(myRatingProvider(widget.courseId));
    final showRated = saved != null && !_editing;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _selected > 0 ? colors.primary : colors.outlineVariant,
        ),
      ),
      child:
          showRated ? _buildRated(theme, saved) : _buildPicker(theme, detail),
    );
  }

  /// "Thanks for rating!" with the student's stars and a Change button.
  Widget _buildRated(ThemeData theme, int saved) {
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
              child:
                  Icon(Icons.check_rounded, size: 18, color: colors.onPrimary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Thanks for rating!', style: theme.textTheme.titleSmall),
                  Text('Your rating is saved.',
                      style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                i <= saved ? Icons.star_rounded : Icons.star_border_rounded,
                size: 22,
                color: i <= saved ? colors.secondary : colors.onSurfaceVariant,
              ),
            const Spacer(),
            TextButton(
              onPressed: () => setState(() {
                _editing = true;
                _selected = saved;
              }),
              child: const Text('Change rating'),
            ),
          ],
        ),
      ],
    );
  }

  /// The five tappable stars, their word, and the Submit button.
  Widget _buildPicker(ThemeData theme, CourseDetailState detail) {
    final colors = theme.colorScheme;
    final busy = detail.isRating;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Rate this course', style: theme.textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(
          _selected == 0
              ? 'Tap a star, then submit. You can change it any time.'
              : 'Tap Submit to save your rating.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        RatingStarsPicker(
          selected: _selected,
          enabled: !busy,
          onPick: (stars) => setState(() => _selected = stars),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: (busy || _selected == 0) ? null : _submit,
            child: busy
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.onPrimary,
                    ),
                  )
                : const Text('Submit rating'),
          ),
        ),
        if (detail.ratingError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              detail.ratingError!,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
            ),
          ),
      ],
    );
  }
}

/// The row of five tappable stars with the word for the current pick
/// ("Good") after them.
///
/// Split out so its layout can be tested on its own: five 44px star buttons
/// leave little room on a narrow phone, so the word shrinks to the space that
/// is left instead of running off the card ("Excellent" is the longest).
class RatingStarsPicker extends StatelessWidget {
  /// Stars currently picked (0 = none).
  final int selected;

  /// Whether the stars can be tapped (false while a rating is being sent).
  final bool enabled;

  /// Called with the star count (1–5) when a star is tapped.
  final ValueChanged<int> onPick;

  /// Constructs a [RatingStarsPicker].
  const RatingStarsPicker({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          // Exactly 44x44 (a comfortable tap target): IconButton's own
          // minimum size and padding would otherwise make each one wider.
          SizedBox(
            width: 44,
            height: 44,
            child: IconButton(
              tooltip: 'Rate $i ${i == 1 ? 'star' : 'stars'}',
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: enabled ? () => onPick(i) : null,
              icon: Icon(
                i <= selected ? Icons.star_rounded : Icons.star_border_rounded,
                size: 36,
                color:
                    i <= selected ? colors.secondary : colors.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(width: 6),
        // Takes whatever width the five stars leave and shrinks the word to
        // fit it.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              ratingLabel(selected),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}
