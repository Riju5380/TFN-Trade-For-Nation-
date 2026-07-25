import 'package:flutter/material.dart';

/// Placeholder screen for the Market tab (Bottom nav tab index 2).
///
/// Market section will host Equity, Futures, Options, and Commodity sub-tabs
/// modeled after Angel One layout. Real content will be implemented in a future prompt.
class MarketScreen extends StatelessWidget {
  /// Constructs a [MarketScreen] placeholder widget.
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'Market Screen',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
