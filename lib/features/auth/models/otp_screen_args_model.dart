/// Navigation arguments for [OtpScreen].
library;

import 'otp_purpose_model.dart';
import 'signup_payload_model.dart';

/// Bundles what [OtpScreen] needs to know to verify (or resend) a code,
/// passed via `go_router`'s `extra` from either Signup or Forgot Password.
class OtpScreenArgs {
  /// Which flow triggered this OTP screen.
  final OtpPurpose purpose;

  /// For [OtpPurpose.signup]: the phone number OTP was sent to, needed for
  /// `POST /register/verify-otp`. For [OtpPurpose.passwordReset]: the
  /// email/phone `identifier` originally submitted to Forgot Password,
  /// carried forward to Reset Password (see `API_DOC_from_backend.md` §5.8
  /// — the code is only actually checked when Reset Password submits).
  final String identifier;

  /// The full signup submission, kept only for [OtpPurpose.signup] so the
  /// Resend button can re-call `POST /register` with the same data to
  /// request a fresh code. `null` for [OtpPurpose.passwordReset].
  final SignupPayload? signupPayload;

  /// Constructs [OtpScreenArgs].
  const OtpScreenArgs({
    required this.purpose,
    required this.identifier,
    this.signupPayload,
  });
}
