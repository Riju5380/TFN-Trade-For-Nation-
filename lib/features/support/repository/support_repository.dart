/// Repository layer for the Support feature.
///
/// Per ARCHITECTURE.md, the `repository/` layer is the only place that talks
/// to the backend/API — screens and providers go through [SupportRepository]
/// and never call [ApiClient] directly. See `docs/FLUTTER_APP_API_GUIDE.md`
/// §5.31–5.34 and REQUIREMENTS.md §10 — a ticket is a lead-capture record,
/// not a chat, so there is deliberately no reply/message method here.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/support_ticket_model.dart';

/// Everything the Support screens need from the backend.
abstract class SupportRepository {
  /// `GET /support-tickets` (§5.31) — the signed-in user's own tickets,
  /// newest-first by `updated_at`.
  Future<List<SupportTicket>> fetchTickets({required String token});

  /// `POST /support-tickets` (§5.32) — raise a ticket while logged in. Omit
  /// [contactPhoneNumber] to use the account's own verified number.
  Future<SupportTicket> raiseTicket({
    required String token,
    required SupportTicketChannel channel,
    required String subject,
    String? description,
    String? contactPhoneNumber,
  });

  /// `GET /support-tickets/{id}` (§5.33) — one of the signed-in user's own
  /// tickets. 404s identically for "doesn't exist" and "not yours".
  Future<SupportTicket> fetchTicket(int id, {required String token});

  /// `POST /support-tickets/guest` (§5.34) — the one endpoint in the whole
  /// backend that needs no Bearer token. [phoneNumber] is required here,
  /// unlike [raiseTicket], since there's no account to fall back to.
  Future<SupportTicket> raiseGuestTicket({
    required String phoneNumber,
    required SupportTicketChannel channel,
    required String subject,
    String? description,
  });
}

/// Real [SupportRepository] implementation, calling the backend via
/// [ApiClient].
class ApiSupportRepository implements SupportRepository {
  final ApiClient _client;

  /// Constructs an [ApiSupportRepository] using [client] to make requests.
  ApiSupportRepository(this._client);

  @override
  Future<List<SupportTicket>> fetchTickets({required String token}) async {
    final json = await _client.get('/support-tickets', token: token);
    final data = json['data'] as List<dynamic>;
    return data
        .map((item) => SupportTicket.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<SupportTicket> raiseTicket({
    required String token,
    required SupportTicketChannel channel,
    required String subject,
    String? description,
    String? contactPhoneNumber,
  }) async {
    final json = await _client.post('/support-tickets', token: token, body: {
      'channel': channel.apiValue,
      'subject': subject,
      if (description != null && description.isNotEmpty)
        'description': description,
      if (contactPhoneNumber != null && contactPhoneNumber.isNotEmpty)
        'contact_phone_number': contactPhoneNumber,
    });
    return SupportTicket.fromJson(json['data'] as Map<String, dynamic>);
  }

  @override
  Future<SupportTicket> fetchTicket(int id, {required String token}) async {
    final json = await _client.get('/support-tickets/$id', token: token);
    return SupportTicket.fromJson(json['data'] as Map<String, dynamic>);
  }

  @override
  Future<SupportTicket> raiseGuestTicket({
    required String phoneNumber,
    required SupportTicketChannel channel,
    required String subject,
    String? description,
  }) async {
    final json = await _client.post('/support-tickets/guest', body: {
      'phone_number': phoneNumber,
      'channel': channel.apiValue,
      'subject': subject,
      if (description != null && description.isNotEmpty)
        'description': description,
    });
    return SupportTicket.fromJson(json['data'] as Map<String, dynamic>);
  }
}

/// Provider exposing the [SupportRepository] the app should use.
final supportRepositoryProvider = Provider<SupportRepository>((ref) {
  return ApiSupportRepository(ref.watch(apiClientProvider));
});
