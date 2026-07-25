import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../mock_data/forex_pairs.dart';
import '../../models/instrument_model.dart';

/// Forex tab screen displaying currency pair watchlist data (Phase 1 UI with mock data).
///
/// Presents a list of major foreign exchange currency pairs from [mockForexPairs].
/// Tapping a currency pair navigates to [ForexDetailScreen] via `context.push('/forex/detail')`.
class ForexScreen extends StatelessWidget {
  /// Constructs a [ForexScreen] widget.
  const ForexScreen({super.key});

  /// Navigates to currency pair detail screen for the selected [instrument].
  void _onPairTapped(BuildContext context, Instrument instrument) {
    context.push('/forex/detail', extra: instrument);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: mockForexPairs.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final pair = mockForexPairs[index];
          final isPositive = pair.isPositive;
          final changeColor = isPositive ? Colors.green : Colors.red;
          final changeSign = isPositive ? '+' : '';

          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            onTap: () => _onPairTapped(context, pair),
            title: Row(
              children: [
                Text(
                  pair.symbol,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'FOREX',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            subtitle: Text(
              pair.name,
              style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${pair.price.toStringAsFixed(4)}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: changeColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$changeSign${pair.changeAmount.toStringAsFixed(4)} ($changeSign${pair.changePercent.toStringAsPercent()})',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: changeColor,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Helper extension on double to format percentage values cleanly.
extension _PercentFormatter on double {
  String toStringAsPercent() {
    return '${toStringAsFixed(2)}%';
  }
}
