/// Navigation arguments for [ResetPasswordScreen].
library;

/// Carries what [ResetPasswordScreen] needs to call
/// `POST /forgot-password/reset` — see `API_DOC_from_backend.md` §5.8, which
/// checks the OTP code and sets the new password in a single request.
class ResetPasswordArgs {
  /// The email or phone number originally submitted to Forgot Password.
  final String identifier;

  /// The code the user entered on the OTP screen.
  final String code;

  /// Constructs [ResetPasswordArgs].
  const ResetPasswordArgs({
    required this.identifier,
    required this.code,
  });
}
