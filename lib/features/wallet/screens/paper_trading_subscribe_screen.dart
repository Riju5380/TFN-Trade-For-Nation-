import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../providers/paper_wallet_provider.dart';

/// Subscribe-and-pay page for Paper Trading, opened from the Market tab's
/// gate (docs/paper-trading/PHASE_1_Foundation.md §6.2).
///
/// The page itself holds no payment logic: the "Subscribe" button calls
/// [PaperWalletNotifier.subscribe], which creates the Razorpay order, opens
/// Checkout and verifies the payment. This screen only reacts to the state
/// — spinner while working, an error message when something fails, a "Retry"
/// when the payment went through but verification could not reach the server,
/// and it closes itself once the wallet turns active.
class PaperTradingSubscribeScreen extends ConsumerWidget {
  /// Constructs a [PaperTradingSubscribeScreen].
  const PaperTradingSubscribeScreen({super.key});

  /// Pops this page and shows a confirmation as soon as the wallet becomes
  /// active. `ref.listen` fires only on a CHANGE, so it does not re-trigger
  /// for a user who was already active when the page opened.
  void _closeWhenActive(BuildContext context, WidgetRef ref) {
    ref.listen<PaperWalletState>(paperWalletProvider, (previous, next) {
      final wasActive = previous?.wallet?.isActive ?? false;
      final isActive = next.wallet?.isActive ?? false;
      if (!wasActive && isActive && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Paper Trading is active. Happy trading!')),
        );
        context.pop();
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    _closeWhenActive(context, ref);

    final state = ref.watch(paperWalletProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isExpired = state.wallet?.isExpired ?? false;

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Paper Trading'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              isExpired ? 'Renew Paper Trading' : 'Learn trading risk-free',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Get virtual money and practise on real market prices. Nothing '
              'you do here uses real money.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            const _Benefit(
              icon: Icons.account_balance_wallet_outlined,
              text: 'A virtual wallet to trade with for the whole quarter',
            ),
            const _Benefit(
              icon: Icons.show_chart_rounded,
              text: 'Real market prices for equity, futures, options and '
                  'commodity',
            ),
            const _Benefit(
              icon: Icons.shield_outlined,
              text: 'Virtual money only — prices are from third parties and '
                  'this is not investment advice',
            ),
            const SizedBox(height: 24),
            if (state.subscribeError != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  state.subscribeError!,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.onErrorContainer),
                ),
              ),
              const SizedBox(height: 16),
            ],
            FilledButton(
              onPressed: state.isSubscribing
                  ? null
                  : () => ref.read(paperWalletProvider.notifier).subscribe(),
              child: state.isSubscribing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_buttonLabel(state, isExpired)),
            ),
          ],
        ),
      ),
    );
  }

  /// Label for the main button: "Retry" when a payment is waiting to be
  /// verified (so the user knows they will not pay twice), otherwise
  /// "Renew" or "Subscribe".
  String _buttonLabel(PaperWalletState state, bool isExpired) {
    if (state.hasPendingVerification) return 'Retry';
    return isExpired ? 'Renew' : 'Subscribe';
  }
}

/// One icon + sentence row in the benefits list.
class _Benefit extends StatelessWidget {
  /// Leading icon.
  final IconData icon;

  /// The benefit text.
  final String text;

  /// Constructs a [_Benefit] row.
  const _Benefit({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
