/// Data model for the Live Calls feature in TFN (Trade For Nation).
///
/// Defines [CallCategory], one admin-managed advisory category (e.g.
/// "Intraday", "Forex") with the business phone number users are routed to.
library;

/// Represents one Live Calls category card shown in the app.
///
/// Per REQUIREMENTS.md §5a, both [name] and [phoneNumber] are admin-editable
/// and dynamic on the backend — this model just carries whatever the admin
/// has currently configured. Phase 1 uses dummy values from `mock_data/`.
class CallCategory {
  /// Unique identifier for the category.
  final String id;

  /// Display name of the advisory category (e.g. "Intraday", "Forex").
  final String name;

  /// Business phone number the native dialer is pre-filled with on tap.
  final String phoneNumber;

  /// Constructs a [CallCategory].
  const CallCategory({
    required this.id,
    required this.name,
    required this.phoneNumber,
  });
}
