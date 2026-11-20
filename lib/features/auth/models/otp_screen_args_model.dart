/// Navigation arguments for [OtpScreen].
library;

import 'otp_purpose_model.dart';

/// Bundles what [OtpScreen] needs to know to verify (or resend) a code,
/// passed via `go_router`'s `extra` from either Signup, Login (unverified
/// account), or Forgot Password.
class OtpScreenArgs {
  /// Which flow triggered this OTP screen.
  final OtpPurpose purpose;

  /// For [OtpPurpose.signup]: the phone number OTP was sent to, needed for
  /// `POST /register/verify-otp`. For [OtpPurpose.passwordReset]: the
  /// email/phone `identifier` originally submitted to Forgot Password,
  /// carried forward to Reset Password.
  final String identifier;

  /// The MSG91 request ID returned by [OtpProviderService.sendOtp] for the
  /// code that was just sent to [identifier] — set whenever [identifier] is
  /// a phone number (signup is always phone, so always set there;
  /// password-reset only when the phone method was chosen). `null` for an
  /// email identifier, which never goes through MSG91 at all — [OtpScreen]
  /// shows a plain code-entry box in that case instead of calling
  /// [OtpProviderService.verifyOtp]/[OtpProviderService.retryOtp].
  final String? reqId;

  /// Constructs [OtpScreenArgs].
  const OtpScreenArgs({
    required this.purpose,
    required this.identifier,
    this.reqId,
  });
}
