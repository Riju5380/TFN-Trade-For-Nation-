/// Test doubles for the Paper Trading wallet — no real network touched by any
/// widget test that uses these.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/features/wallet/models/paper_wallet_model.dart';
import 'package:tfn/features/wallet/models/subscription_order_model.dart';
import 'package:tfn/features/wallet/repository/paper_wallet_repository.dart';

/// A wallet that is active for the next 60 days.
PaperWallet activeTestWallet() => PaperWallet(
      balance: 100000,
      isActive: true,
      quarterStart: DateTime.now().subtract(const Duration(days: 30)),
      quarterEnd: DateTime.now().add(const Duration(days: 60)),
    );

/// A wallet whose quarter ended 5 days ago.
PaperWallet expiredTestWallet() => PaperWallet(
      balance: 0,
      isActive: false,
      quarterStart: DateTime.now().subtract(const Duration(days: 95)),
      quarterEnd: DateTime.now().subtract(const Duration(days: 5)),
    );

/// In-memory [PaperWalletRepository]. Defaults to an ACTIVE wallet so the
/// Market tab is reachable in every existing test; set [wallet] to something
/// else to test the gate, or an `*Error` field to make a call throw.
class FakePaperWalletRepository implements PaperWalletRepository {
  /// What [fetchWallet] returns, and what [verifySubscription] returns after
  /// it succeeds.
  PaperWallet wallet;

  /// What [verifySubscription] returns on success (an active wallet).
  PaperWallet walletAfterVerify;

  /// Set to make [fetchWallet] throw (any object, e.g. an `ApiException`).
  Object? fetchError;

  /// Set to make [subscribe] throw.
  Object? subscribeError;

  /// Set to make [verifySubscription] throw. Cleared by the test to simulate
  /// "the network came back".
  Object? verifyError;

  /// How many times each call ran — lets tests assert "verify retried, subscribe
  /// NOT called again".
  int fetchCalls = 0;
  int subscribeCalls = 0;
  int verifyCalls = 0;

  /// Constructs the fake. Defaults: active wallet, everything succeeds.
  FakePaperWalletRepository(
      {PaperWallet? wallet, PaperWallet? walletAfterVerify})
      : wallet = wallet ?? activeTestWallet(),
        walletAfterVerify = walletAfterVerify ?? activeTestWallet();

  @override
  Future<PaperWallet> fetchWallet({required String token}) async {
    fetchCalls++;
    if (fetchError != null) throw fetchError!;
    return wallet;
  }

  @override
  Future<SubscriptionOrder> subscribe({required String token}) async {
    subscribeCalls++;
    if (subscribeError != null) throw subscribeError!;
    return const SubscriptionOrder(
      paymentId: 42,
      orderId: 'order_test123',
      amount: 999,
      currency: 'INR',
      key: 'rzp_test_key',
    );
  }

  @override
  Future<PaperWallet> verifySubscription(
    int paymentId, {
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String token,
  }) async {
    verifyCalls++;
    if (verifyError != null) throw verifyError!;
    wallet = walletAfterVerify;
    return walletAfterVerify;
  }
}

/// Overrides for tests: swaps the real wallet repository for [repository]
/// (an active wallet by default). Combine with `loggedInAuthOverrides()`.
List<Override> paperWalletOverrides({FakePaperWalletRepository? repository}) {
  return [
    paperWalletRepositoryProvider
        .overrideWithValue(repository ?? FakePaperWalletRepository()),
  ];
}
