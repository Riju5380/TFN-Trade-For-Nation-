/// Wraps the `razorpay_flutter` Checkout SDK so the rest of the app never
/// touches its callback-based [Razorpay] API directly.
library;

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

/// The outcome of one [RazorpayCheckoutService.checkout] call.
///
/// A plain result object (not a thrown exception) since "the user backed
/// out of the payment sheet" is an expected, non-error outcome that callers
/// need to tell apart from a real failure — see [cancelled].
class RazorpayCheckoutResult {
  /// True if the payment succeeded — [paymentId]/[orderId]/[signature] are
  /// then all non-null and ready to send to `POST
  /// /course-purchases/{id}/verify` (§5.23).
  final bool success;

  /// True if the user dismissed the checkout sheet without paying — not an
  /// error, just "try again whenever you're ready."
  final bool cancelled;

  /// Razorpay's payment id, only present on [success].
  final String? paymentId;

  /// Razorpay's order id, only present on [success].
  final String? orderId;

  /// Razorpay's payment signature, only present on [success].
  final String? signature;

  /// A user-facing message, only present when neither [success] nor
  /// [cancelled] — a real failure (network error, invalid options, etc).
  final String? errorMessage;

  const RazorpayCheckoutResult._({
    required this.success,
    required this.cancelled,
    this.paymentId,
    this.orderId,
    this.signature,
    this.errorMessage,
  });

  /// A successful checkout, carrying the three fields `verify()` needs.
  const RazorpayCheckoutResult.success({
    required String paymentId,
    required String orderId,
    required String signature,
  }) : this._(
          success: true,
          cancelled: false,
          paymentId: paymentId,
          orderId: orderId,
          signature: signature,
        );

  /// The user dismissed the checkout sheet without paying.
  const RazorpayCheckoutResult.cancelled()
      : this._(success: false, cancelled: true);

  /// A real failure — network error, invalid options, or Razorpay itself
  /// rejecting the attempt.
  const RazorpayCheckoutResult.failure(String message)
      : this._(success: false, cancelled: false, errorMessage: message);
}

/// Opens Razorpay Checkout for one order and resolves once the user
/// succeeds, cancels, or the payment fails.
///
/// An interface (rather than a concrete class) so widget tests can override
/// [razorpayCheckoutServiceProvider] with an in-memory fake instead of
/// touching the real SDK's platform channels — see
/// `test/helpers/fake_payments.dart`.
abstract class RazorpayCheckoutService {
  /// Opens Checkout for [orderId] (from `POST /courses/{id}/purchase`,
  /// §5.22) using [keyId] and [amountInPaise] (the backend returns rupees —
  /// callers must multiply by 100 before calling this).
  Future<RazorpayCheckoutResult> checkout({
    required String keyId,
    required String orderId,
    required int amountInPaise,
    required String currency,
    String? name,
    String? description,
  });
}

/// Real [RazorpayCheckoutService] backed by the `razorpay_flutter` plugin.
class RazorpayFlutterCheckoutService implements RazorpayCheckoutService {
  @override
  Future<RazorpayCheckoutResult> checkout({
    required String keyId,
    required String orderId,
    required int amountInPaise,
    required String currency,
    String? name,
    String? description,
  }) {
    final razorpay = Razorpay();
    final completer = Completer<RazorpayCheckoutResult>();

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS,
        (PaymentSuccessResponse response) {
      if (completer.isCompleted) return;
      completer.complete(RazorpayCheckoutResult.success(
        paymentId: response.paymentId!,
        orderId: response.orderId!,
        signature: response.signature!,
      ));
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR,
        (PaymentFailureResponse response) {
      if (completer.isCompleted) return;
      // Razorpay reports a plain user-dismiss as a "payment error" with
      // this specific code — surfaced separately so the UI doesn't scare
      // the user with a failure message for just backing out.
      completer.complete(response.code == Razorpay.PAYMENT_CANCELLED
          ? const RazorpayCheckoutResult.cancelled()
          : RazorpayCheckoutResult.failure(
              response.message ?? 'Payment failed.'));
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET,
        (ExternalWalletResponse response) {
      // This app doesn't implement a separate "confirm payment via an
      // external wallet app" step, so treat it the same as a failure rather
      // than leaving the completer (and the caller's spinner) hanging.
      if (completer.isCompleted) return;
      completer.complete(const RazorpayCheckoutResult.failure(
        'Please complete the payment inside Razorpay Checkout.',
      ));
    });

    razorpay.open({
      'key': keyId,
      'order_id': orderId,
      'amount': amountInPaise,
      'currency': currency,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
    });

    return completer.future.whenComplete(razorpay.clear);
  }
}

/// Provider exposing the [RazorpayCheckoutService] the app should use.
///
/// Overridden with an in-memory fake in widget tests.
final razorpayCheckoutServiceProvider = Provider<RazorpayCheckoutService>(
  (ref) => RazorpayFlutterCheckoutService(),
);
