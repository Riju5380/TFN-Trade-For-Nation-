/// Riverpod providers for the Live Calls feature.
///
/// Exposes the dynamic category list and the user's access-eligibility state.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../mock_data/live_call_categories.dart';
import '../models/call_category_model.dart';

/// Provider exposing the list of admin-managed [CallCategory] entries.
///
/// Returns mock data during Phase 1. In later phases this will fetch the
/// live category/number list from the backend (see REQUIREMENTS.md §5a).
final liveCallCategoriesProvider = Provider<List<CallCategory>>((ref) {
  return mockCallCategories;
});

/// Whether the current user can access Live Calls.
///
/// Real eligibility is "has an active course purchase OR has topped up the
/// virtual wallet" (exact wallet threshold still unconfirmed — see
/// REQUIREMENTS.md Open Questions #7). Neither auth nor wallet logic exists
/// yet (Phase 2/5), so Phase 1 models this as a plain toggle defaulting to
/// "not eligible" — this lets [LiveCallsScreen] demonstrate both the locked
/// and unlocked states without real backend data.
final liveCallsAccessProvider = StateProvider<bool>((ref) => false);
