import 'package:flutter/material.dart';
import '../../../core/widgets/tfn_app_bar.dart';

/// Top-level Wallet screen reachable from the persistent top bar icon across all tabs.
///
/// Displays virtual trading balance and real-money transaction history.
/// Real content will be implemented in a future prompt.
class WalletScreen extends StatelessWidget {
  /// Constructs a [WalletScreen] placeholder widget.
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: TfnAppBar(pageTitle: 'Wallet'),
      body: Center(
        child: Text(
          'Wallet Screen',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
