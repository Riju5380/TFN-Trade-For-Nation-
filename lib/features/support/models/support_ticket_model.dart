/// Data model for the Support feature in TFN (Trade For Nation).
///
/// Mirrors the `SupportTicket` JSON shape returned by every endpoint in
/// `docs/FLUTTER_APP_API_GUIDE.md` §5.31–5.34. Per REQUIREMENTS.md §10, a ticket
/// is a lead-capture record, not a chat — this model has no message-thread
/// field of any kind, by design.
library;

/// How the support team should reach a ticket's contact — chosen by the
/// user when raising it. A fixed backend list (§5.32), safe to switch on
/// exhaustively.
enum SupportTicketChannel {
  /// Support messages the contact number on WhatsApp.
  text,

  /// Support phones the contact number.
  call,
}

/// A ticket's current lifecycle stage — purely informational; the app never
/// changes this itself (§10).
enum SupportTicketStatus {
  /// Raised, not yet picked up by a support team member.
  open,

  /// A support team member is actively working it.
  inProgress,

  /// The support team considers this resolved.
  resolved,

  /// The support team declined this ticket (e.g. spam or out of scope).
  /// Added in the 12 Oct 2026 API guide (§5.31–5.34).
  rejected,

  /// Closed — no further action expected. The current API guide no longer
  /// lists this value (it says `rejected` instead), but it's kept so older
  /// tickets that still carry it keep displaying correctly.
  closed,
}

/// Short display labels for [SupportTicketChannel].
extension SupportTicketChannelLabel on SupportTicketChannel {
  /// A human-readable label, e.g. "Phone Call".
  String get label => switch (this) {
        SupportTicketChannel.text => 'WhatsApp Message',
        SupportTicketChannel.call => 'Phone Call',
      };

  /// The wire value this channel is sent/received as, e.g. `"call"`.
  String get apiValue => switch (this) {
        SupportTicketChannel.text => 'text',
        SupportTicketChannel.call => 'call',
      };
}

/// Short display labels for [SupportTicketStatus].
extension SupportTicketStatusLabel on SupportTicketStatus {
  /// A human-readable label, e.g. "In Progress".
  String get label => switch (this) {
        SupportTicketStatus.open => 'Open',
        SupportTicketStatus.inProgress => 'In Progress',
        SupportTicketStatus.resolved => 'Resolved',
        SupportTicketStatus.rejected => 'Rejected',
        SupportTicketStatus.closed => 'Closed',
      };
}

/// One support ticket — a lead-capture record for a human support team to
/// follow up on outside the app (§10). Returned in identical shape by all
/// four endpoints in §5.31–5.34.
class SupportTicket {
  /// Stable identifier — used to fetch this ticket's own detail (§5.33).
  final int id;

  /// How the support team should reach [contactPhoneNumber].
  final SupportTicketChannel channel;

  /// A short line describing what the ticket is about. Always required by
  /// the backend, for either channel.
  final String subject;

  /// A longer free-text explanation — optional, may be `null`.
  final String? description;

  /// Where this ticket currently stands. The app never sets this directly.
  final SupportTicketStatus status;

  /// The number the support team will contact. For a logged-in user this
  /// defaults to their account's own verified number unless overridden.
  final String contactPhoneNumber;

  /// When the ticket was first raised.
  final DateTime createdAt;

  /// When the ticket was last touched (by the support team's own admin
  /// panel) — the ticket list is sorted newest-first by this (§5.31).
  final DateTime updatedAt;

  /// Constructs a [SupportTicket].
  const SupportTicket({
    required this.id,
    required this.channel,
    required this.subject,
    this.description,
    required this.status,
    required this.contactPhoneNumber,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Parses a [SupportTicket] from the backend's JSON object shape —
  /// identical across §5.31–5.34.
  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: json['id'] as int,
      channel: _channelFromJson(json['channel'] as String),
      subject: json['subject'] as String,
      description: json['description'] as String?,
      status: _statusFromJson(json['status'] as String),
      contactPhoneNumber: json['contact_phone_number'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  static SupportTicketChannel _channelFromJson(String value) {
    switch (value) {
      case 'text':
        return SupportTicketChannel.text;
      case 'call':
        return SupportTicketChannel.call;
      default:
        throw FormatException('Unknown support ticket channel: $value');
    }
  }

  /// Maps the backend's raw `status` string to a [SupportTicketStatus].
  static SupportTicketStatus _statusFromJson(String value) {
    switch (value) {
      case 'open':
        return SupportTicketStatus.open;
      case 'in_progress':
        return SupportTicketStatus.inProgress;
      case 'resolved':
        return SupportTicketStatus.resolved;
      case 'rejected':
        return SupportTicketStatus.rejected;
      case 'closed':
        return SupportTicketStatus.closed;
      default:
        // An unknown future status must not crash the whole ticket list —
        // `status` is purely informational (§5.31), so show it as Open.
        return SupportTicketStatus.open;
    }
  }
}
