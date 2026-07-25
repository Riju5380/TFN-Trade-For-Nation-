/// Enumeration defining the context or purpose of OTP verification in authentication.
enum OtpPurpose {
  /// OTP verification triggered during new user registration/signup.
  signup,

  /// OTP verification triggered during password reset recovery flow.
  passwordReset,
}
