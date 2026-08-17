/// Exception type for MSG91 OTP-provider errors.
///
/// The SDK (`sendotp_flutter_sdk`) reports failure two different ways: some
/// calls throw a raw [Exception] (network/transport failure), others just
/// return a `{'type': 'error', 'message': '...'}` map (business-logic
/// failure, e.g. wrong/expired code). [OtpProviderService] normalizes both
/// into this one type so screens only need one `catch` clause.
library;

/// Thrown by [OtpProviderService] whenever MSG91 reports an OTP send,
/// retry, or verify failure.
class OtpProviderException implements Exception {
  /// A human-readable description of what went wrong, suitable for showing
  /// directly to the user.
  final String message;

  /// Constructs an [OtpProviderException].
  const OtpProviderException(this.message);

  @override
  String toString() => 'OtpProviderException($message)';
}
