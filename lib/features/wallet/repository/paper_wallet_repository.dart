/// Data access for the Paper Trading subscription and wallet
/// (docs/paper-trading/PHASE_1_Foundation.md §3 and §9).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/paper_wallet_model.dart';
import '../models/subscription_order_model.dart';

/// The three calls the Phase 1 gate needs. An interface (not just the API
/// class) so widget tests can override [paperWalletRepositoryProvider] with an
/// in-memory fake instead of hitting the network — same pattern as the other
/// features' repositories.
abstract class PaperWalletRepository {
  /// `GET /paper-trading/wallet` — balance, `is_active`, quarter dates.
  /// Works without an active wallet (it is how the app finds out).
  Future<PaperWallet> fetchWallet({required String token});

  /// `POST /paper-trading/subscribe` — creates the Razorpay order.
  /// Throws an [ApiException] with `404 "Paper Trading isn't configured yet."`
  /// when the admin has not set a plan.
  Future<SubscriptionOrder> subscribe({required String token});

  /// `POST /paper-trading/subscriptions/{paymentId}/verify` — checks the
  /// Razorpay signature and credits the wallet. Returns the new wallet.
  /// Also returns the wallet (not an error) when the payment was
  /// `"Already verified."`, so a retry after a lost response just succeeds.
  Future<PaperWallet> verifySubscription(
    int paymentId, {
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String token,
  });
}

/// Real [PaperWalletRepository] talking to the Laravel backend.
class ApiPaperWalletRepository implements PaperWalletRepository {
  final ApiClient _client;

  /// Constructs the repository around a shared [ApiClient].
  ApiPaperWalletRepository(this._client);

  @override
  Future<PaperWallet> fetchWallet({required String token}) async {
    final json = await _client.get('/paper-trading/wallet', token: token);
    return PaperWallet.fromJson(json['wallet'] as Map<String, dynamic>);
  }

  @override
  Future<SubscriptionOrder> subscribe({required String token}) async {
    final json = await _client.post('/paper-trading/subscribe', token: token);
    return SubscriptionOrder.fromJson(json);
  }

  @override
  Future<PaperWallet> verifySubscription(
    int paymentId, {
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String token,
  }) async {
    final json = await _client.post(
      '/paper-trading/subscriptions/$paymentId/verify',
      body: {
        'razorpay_order_id': razorpayOrderId,
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_signature': razorpaySignature,
      },
      token: token,
    );
    return PaperWallet.fromJson(json['wallet'] as Map<String, dynamic>);
  }
}

/// Provider exposing the [PaperWalletRepository] the app should use.
/// Overridden with a fake in widget tests.
final paperWalletRepositoryProvider = Provider<PaperWalletRepository>(
  (ref) => ApiPaperWalletRepository(ref.watch(apiClientProvider)),
);
