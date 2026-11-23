import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/indicator_settings_model.dart';
import '../providers/chart_indicators_provider.dart';

/// The bottom sheet where the user switches chart indicators on and off.
///
/// Reads and writes [chartIndicatorsProvider], so every change shows on the
/// chart straight away (the sheet is a window onto the same state, not a form
/// with an Apply button). Open it with [showIndicatorsSheet].
class IndicatorsSheet extends ConsumerWidget {
  /// Constructs an [IndicatorsSheet].
  const IndicatorsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(chartIndicatorsProvider);
    final notifier = ref.read(chartIndicatorsProvider.notifier);
    final theme = Theme.of(context);

    Widget tile(
      String title,
      String subtitle,
      bool value,
      IndicatorSettings Function(IndicatorSettings current, bool on) change,
    ) {
      return CheckboxListTile(
        value: value,
        title: Text(title),
        subtitle: Text(subtitle),
        controlAffinity: ListTileControlAffinity.trailing,
        // Read the LATEST settings at tap time, not the ones captured when the
        // sheet last built: two quick taps must not overwrite each other.
        onChanged: (on) => notifier.state = change(notifier.state, on ?? false),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child:
                        Text('Indicators', style: theme.textTheme.titleMedium),
                  ),
                  TextButton(
                    onPressed: settings.isEmpty
                        ? null
                        : () => notifier.state = const IndicatorSettings(),
                    child: const Text('Clear all'),
                  ),
                ],
              ),
            ),
            tile(
              'SMA 20',
              'Simple moving average, drawn on the price',
              settings.sma,
              (now, on) => now.copyWith(sma: on),
            ),
            tile(
              'EMA 20',
              'Exponential moving average, drawn on the price',
              settings.ema,
              (now, on) => now.copyWith(ema: on),
            ),
            tile(
              'Bollinger Bands 20, 2',
              'Average with bands two standard deviations away',
              settings.bollinger,
              (now, on) => now.copyWith(bollinger: on),
            ),
            tile(
              'RSI 14',
              'Relative Strength Index, 0–100, in its own panel',
              settings.rsi,
              (now, on) => now.copyWith(rsi: on),
            ),
            tile(
              'MACD 12, 26, 9',
              'Momentum line, signal and histogram, in its own panel',
              settings.macd,
              (now, on) => now.copyWith(macd: on),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Calculated on the device from the candles shown. They are '
                'visual aids only and never place an order.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the [IndicatorsSheet] as a modal bottom sheet over [context].
Future<void> showIndicatorsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => const IndicatorsSheet(),
  );
}
