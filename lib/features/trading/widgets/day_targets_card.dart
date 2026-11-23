import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/candle_model.dart';
import '../providers/chart_provider.dart';

/// The "Day's Targets" card on an instrument's detail page: the pivot and the
/// three resistance (R) and three support (S) levels the server computed from
/// the previous trading day (docs/paper-trading/PHASE_1 §6.6).
///
/// States: loading → nothing yet; no previous trading day → a short note; a
/// failed request → a note with Retry. The levels are guides only — they never
/// place an order.
class DayTargetsCard extends ConsumerWidget {
  /// The instrument whose targets to show.
  final int instrumentId;

  /// Constructs a [DayTargetsCard].
  const DayTargetsCard({super.key, required this.instrumentId});

  /// "2026-11-20" → "20 Nov", or the text unchanged if it is not a date.
  static String _day(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final targets = ref.watch(dayTargetsProvider(instrumentId));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: targets.when(
        loading: () => const SizedBox(
          height: 24,
          child: Center(child: LinearProgressIndicator(minHeight: 2)),
        ),
        error: (error, _) => Row(
          children: [
            const Expanded(child: Text("Day's Targets could not be loaded.")),
            TextButton(
              onPressed: () => ref.invalidate(dayTargetsProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
        data: (value) => value == null
            ? Text(
                "Day's Targets are not available yet for this instrument.",
                style: theme.textTheme.bodyMedium,
              )
            : _ladder(context, value),
      ),
    );
  }

  /// The seven levels from R3 at the top down to S3, with a heading.
  Widget _ladder(BuildContext context, DayTargets t) {
    final theme = Theme.of(context);
    final up = theme.colorScheme.primary;
    final down = theme.colorScheme.error;
    Widget row(String label, double value, Color color) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
            Text(
              value.toStringAsFixed(2),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("Day's Targets", style: theme.textTheme.titleSmall),
            Text(
              'Based on ${_day(t.basedOn)}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 8),
        row('R3', t.r3, down),
        row('R2', t.r2, down),
        row('R1', t.r1, down),
        row('Pivot', t.pivot, theme.colorScheme.tertiary),
        row('S1', t.s1, up),
        row('S2', t.s2, up),
        row('S3', t.s3, up),
        const SizedBox(height: 6),
        Text(
          'Guide levels only — they never place an order.',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
