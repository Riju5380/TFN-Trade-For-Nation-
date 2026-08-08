/// Riverpod providers for the Live Calls feature.
///
/// Exposes the admin-posted message feed and the user's access-eligibility
/// state.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../mock_data/live_call_messages.dart';
import '../models/admin_message_model.dart';

/// Provider exposing the admin-posted [AdminMessage] feed, newest first.
///
/// Returns mock data during Phase 1. In later phases this will fetch the
/// live message feed from the backend (see REQUIREMENTS.md §5a).
final liveCallMessagesProvider = Provider<List<AdminMessage>>((ref) {
  final messages = [...mockCallMessages];
  messages.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
  return messages;
});

/// Whether the current user can access Live Calls.
///
/// Real eligibility is "has an active course purchase OR has topped up the
/// virtual wallet" (exact wallet threshold still unconfirmed — see
/// REQUIREMENTS.md Open Questions #5). Neither auth nor wallet logic exists
/// yet (Phase 2/5), so Phase 1 models this as a plain toggle defaulting to
/// "not eligible" — this lets [LiveCallsScreen] demonstrate both the locked
/// and unlocked states without real backend data.
final liveCallsAccessProvider = StateProvider<bool>((ref) => false);
