/// Wraps MSG91's `sendotp_flutter_sdk` widget so the rest of the app never
/// touches [OTPWidget] directly.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sendotp_flutter_sdk/sendotp_flutter_sdk.dart';

import 'otp_provider_config.dart';
import 'otp_provider_exception.dart';

/// Sends, retries, and verifies OTPs through the MSG91 widget.
///
/// An interface (rather than a concrete class) so widget tests can override
/// [otpProviderServiceProvider] with an in-memory fake instead of touching
/// the real SDK's platform channels and network calls — see
/// `test/helpers/fake_auth.dart`.
abstract class OtpProviderService {
  /// Triggers an OTP send to [identifier] (a phone number with country
  /// code, or an email address) and returns the request ID MSG91 needs for
  /// [retryOtp]/[verifyOtp].
  Future<String> sendOtp(String identifier);

  /// Re-sends the OTP for an existing [reqId] on its original channel.
  Future<void> retryOtp(String reqId);

  /// Verifies [otp] against [reqId] and returns the access token MSG91
  /// hands back on success (see `docs/FLUTTER_APP_API_GUIDE.md` §3) — this is
  /// what gets forwarded to the backend as `access_token`, not [reqId].
  /// Throws [OtpProviderException] if the code is wrong, expired, or MSG91
  /// is unreachable.
  Future<String> verifyOtp({required String reqId, required String otp});
}

/// Real [OtpProviderService] backed by [OTPWidget].
class Msg91OtpProviderService implements OtpProviderService {
  bool _initialized = false;

  /// Initializes [OTPWidget] on first use — lazy, rather than an explicit
  /// `main()` step, so nothing has to remember to call it before the first
  /// send.
  void _ensureInitialized() {
    if (_initialized) return;
    OTPWidget.initializeWidget(
      OtpProviderConfig.widgetId,
      OtpProviderConfig.authToken,
    );
    _initialized = true;
  }

  /// MSG91 expects phone identifiers as digits only (country code, no
  /// leading `+`); email identifiers pass through unchanged.
  String _normalize(String identifier) =>
      identifier.startsWith('+') ? identifier.substring(1) : identifier;

  @override
  Future<String> sendOtp(String identifier) async {
    if (!OtpProviderConfig.isConfigured) {
      throw const OtpProviderException(
        'OTP provider is not configured — missing widgetId/authToken.',
      );
    }
    _ensureInitialized();
    final response = await _call(
      () => OTPWidget.sendOTP({'identifier': _normalize(identifier)}),
      failureMessage: 'Could not send the verification code.',
    );
    if (response.containsKey('access-token')) {
      // MSG91's dashboard can be configured to skip the OTP challenge
      // entirely for recently-verified identifiers ("invisible" success).
      // This app's flow always expects a code to enter, so treat that as
      // a configuration problem rather than silently mis-reading a reqId.
      throw const OtpProviderException(
        'Provider skipped the OTP challenge — check the widget\'s '
        '"Mobile Integration" dashboard settings.',
      );
    }
    final reqId = response['message'] as String?;
    if (reqId == null || reqId.isEmpty) {
      throw const OtpProviderException(
        'OTP provider did not return a request ID.',
      );
    }
    return reqId;
  }

  @override
  Future<void> retryOtp(String reqId) async {
    _ensureInitialized();
    await _call(
      () => OTPWidget.retryOTP({'reqId': reqId}),
      failureMessage: 'Could not resend the verification code.',
    );
  }

  @override
  Future<String> verifyOtp({required String reqId, required String otp}) async {
    _ensureInitialized();
    final response = await _call(
      () => OTPWidget.verifyOTP({'reqId': reqId, 'otp': otp}),
      failureMessage: 'That code is incorrect or has expired.',
    );
    // The SDK's own example (sendotp_flutter_sdk's example.dart) reuses
    // 'message' as the general-purpose payload field — it holds the reqId
    // on a successful sendOTP, so by the same convention it holds the
    // access token on a successful verifyOTP. 'access-token' is a distinct,
    // sendOTP-only key used solely for the "identifier already verified, no
    // OTP needed" case (see the check in sendOtp above) — it never appears
    // in a verifyOTP response.
    debugPrint('OtpProviderService: verifyOtp success response — $response');
    final accessToken = response['message'] as String?;
    if (accessToken == null || accessToken.isEmpty) {
      throw const OtpProviderException(
        'Verification succeeded but no access token was returned.',
      );
    }
    return accessToken;
  }

  /// Runs an [OTPWidget] call, converting both a thrown [Exception] and a
  /// `{'type': 'error', ...}` response into [OtpProviderException]. The
  /// underlying error is only ever `debugPrint`-ed, never shown to the user
  /// — MSG91's raw exception text can include request/response internals
  /// not meant for a screen, but it's invaluable while debugging a failed
  /// send/retry/verify (e.g. a bad `widgetId`/`authToken` vs. no network
  /// reaching MSG91 both surface as [failureMessage] otherwise, with no way
  /// to tell them apart from the UI alone).
  Future<Map<String, dynamic>> _call(
    Future<Map<String, dynamic>?> Function() call, {
    required String failureMessage,
  }) async {
    Map<String, dynamic>? response;
    try {
      response = await call();
    } catch (error) {
      debugPrint('OtpProviderService: MSG91 call failed — $error');
      throw OtpProviderException(failureMessage);
    }
    if (response == null || response['type'] != 'success') {
      throw OtpProviderException(
        (response?['message'] as String?) ?? failureMessage,
      );
    }
    return response;
  }
}

/// Provider exposing the [OtpProviderService] the app should use.
///
/// Overridden with an in-memory fake in widget tests.
final otpProviderServiceProvider =
    Provider<OtpProviderService>((ref) => Msg91OtpProviderService());
