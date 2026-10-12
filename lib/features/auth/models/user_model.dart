/// Data model for the authenticated user in TFN (Trade For Nation).
///
/// Mirrors the `User` JSON object returned by the backend — see
/// `docs/FLUTTER_APP_API_GUIDE.md` §5.2 (and §5.6, which returns the same shape
/// unwrapped).
library;

/// Represents the currently logged-in user, as returned by the backend.
class User {
  /// The user's numeric ID.
  final int id;

  /// Full name entered at signup.
  final String name;

  /// Unique username.
  final String username;

  /// Email address.
  final String email;

  /// Phone number, with country code, exactly as stored by the backend.
  final String phoneNumber;

  /// When the phone number was OTP-verified, or `null` if not yet verified.
  final DateTime? phoneVerifiedAt;

  /// Whether an admin has suspended this account.
  final bool isActive;

  /// Constructs a [User].
  const User({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.phoneNumber,
    required this.phoneVerifiedAt,
    required this.isActive,
  });

  /// Parses a [User] from the backend's JSON object shape.
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      name: json['name'] as String,
      username: json['username'] as String,
      email: json['email'] as String,
      phoneNumber: json['phone_number'] as String,
      phoneVerifiedAt: json['phone_verified_at'] == null
          ? null
          : DateTime.parse(json['phone_verified_at'] as String),
      isActive: json['is_active'] as bool,
    );
  }
}
