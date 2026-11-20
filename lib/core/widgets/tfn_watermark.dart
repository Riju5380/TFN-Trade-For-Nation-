import 'package:flutter/material.dart';

/// A faint monospace label (the learner's name and masked phone) drawn over
/// lesson content so leaked screen recordings can be traced.
///
/// Pass [text] from `watermarkLabel`. An empty [text] draws nothing. The label
/// ignores touches, so it never gets in the way of the controls beneath it.
class TfnWatermark extends StatelessWidget {
  /// The text to draw.
  final String text;

  /// Text colour; defaults to a translucent white suited to dark video.
  final Color color;

  /// Constructs a [TfnWatermark].
  const TfnWatermark({
    super.key,
    required this.text,
    this.color = const Color(0x66FFFFFF),
  });

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();

    return IgnorePointer(
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontSize: 11,
              letterSpacing: 0.6,
            ),
      ),
    );
  }
}
