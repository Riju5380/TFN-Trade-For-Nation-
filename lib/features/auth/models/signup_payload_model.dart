/// Data model bundling everything `POST /register` needs.
///
/// See `docs/FLUTTER_APP_API_GUIDE.md` §5.2. Also carried along to the OTP screen
/// (via [OtpScreenArgs] in `otp_screen_args_model.dart`) so the Resend
/// button can re-submit the exact same registration and request a fresh
/// code — the doc's documented recovery path for a dead OTP code.
library;

/// Everything needed to call `POST /register`.
class SignupPayload {
  /// Full name entered at signup.
  final String name;

  /// Chosen username (must be unique, letters/numbers/dashes/underscores only).
  final String username;

  /// Email address (must be unique).
  final String email;

  /// Phone number with country code (must be unique).
  final String phoneNumber;

  /// Chosen password (minimum 8 characters).
  final String password;

  /// Must match [password] exactly.
  final String passwordConfirmation;

  /// Whether the Terms & Conditions checkbox was ticked — must be `true`.
  final bool termsAccepted;

  /// Constructs a [SignupPayload].
  const SignupPayload({
    required this.name,
    required this.username,
    required this.email,
    required this.phoneNumber,
    required this.password,
    required this.passwordConfirmation,
    required this.termsAccepted,
  });
}
