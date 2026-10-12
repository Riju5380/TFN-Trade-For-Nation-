/// Navigation arguments for [ResetPasswordScreen].
library;

/// Carries what [ResetPasswordScreen] needs to call
/// `POST /forgot-password/reset`. Exactly one of [code]/[accessToken] is
/// ever set — which one depends on whether Forgot Password's identifier was
/// an email (always [code], checked by the backend itself) or a phone
/// number (always [accessToken], the value MSG91's widget already
/// confirmed on the OTP screen, independently re-verified by the backend —
/// see `docs/FLUTTER_APP_API_GUIDE.md` §3). Use [ResetPasswordArgs.withCode] or
/// [ResetPasswordArgs.withAccessToken] rather than the private constructor
/// directly, so the two can never accidentally both be set.
class ResetPasswordArgs {
  /// The email or phone number originally submitted to Forgot Password.
  final String identifier;

  /// The typed 6-digit code, set only for an email identifier.
  final String? code;

  /// The MSG91 access token the OTP screen already verified, set only for
  /// a phone identifier.
  final String? accessToken;

  const ResetPasswordArgs._({
    required this.identifier,
    this.code,
    this.accessToken,
  });

  /// Constructs [ResetPasswordArgs] for an email identifier.
  const ResetPasswordArgs.withCode({
    required String identifier,
    required String code,
  }) : this._(identifier: identifier, code: code);

  /// Constructs [ResetPasswordArgs] for a phone identifier verified via MSG91.
  const ResetPasswordArgs.withAccessToken({
    required String identifier,
    required String accessToken,
  }) : this._(identifier: identifier, accessToken: accessToken);
}
