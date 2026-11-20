/// Test double for the Razorpay checkout service — no real SDK/platform
/// channel touched by any widget test that uses this.
library;

import 'package:tfn/core/payments/razorpay_checkout_service.dart';

/// In-memory [RazorpayCheckoutService] fake. Defaults to a canned success
/// result — set [nextResult] to control exactly what a test's checkout
/// resolves to (success, cancelled, or a failure).
class FakeRazorpayCheckoutService implements RazorpayCheckoutService {
  /// The default canned success payload.
  static const testPaymentId = 'pay_test123';
  static const testSignature = 'test-signature';

  /// What [checkout] resolves to — defaults to a successful payment.
  RazorpayCheckoutResult nextResult = const RazorpayCheckoutResult.success(
    paymentId: testPaymentId,
    orderId: 'order_test123',
    signature: testSignature,
  );

  /// The most recent arguments passed to [checkout], for assertions.
  String? lastKeyId;
  String? lastOrderId;
  int? lastAmountInPaise;

  @override
  Future<RazorpayCheckoutResult> checkout({
    required String keyId,
    required String orderId,
    required int amountInPaise,
    required String currency,
    String? name,
    String? description,
  }) async {
    lastKeyId = keyId;
    lastOrderId = orderId;
    lastAmountInPaise = amountInPaise;
    return nextResult;
  }
}
