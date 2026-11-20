import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// The gold "PREMIUM" pill shown on paid courses, the video player and the
/// document viewer header.
///
/// Why shared: the same badge appears on course cards, course detail, the
/// lesson screens and Home, so it lives in one place to stay identical.
class TfnPremiumBadge extends StatelessWidget {
  /// When `true` the badge is drawn smaller (used in tight headers).
  final bool compact;

  /// Constructs a [TfnPremiumBadge].
  const TfnPremiumBadge({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fontSize = compact ? 11.0 : 13.0;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 5 : 8,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
        gradient: const LinearGradient(
          colors: [Color(0xFF9A7524), Color(0xFFC09A44)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.workspace_premium_rounded,
              size: compact ? 14 : 18, color: Colors.white),
          SizedBox(width: compact ? 4 : 6),
          Text(
            'PREMIUM',
            style: textTheme.labelMedium?.copyWith(
              color: Colors.white,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}
