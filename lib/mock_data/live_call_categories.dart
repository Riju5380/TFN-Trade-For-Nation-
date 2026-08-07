/// Phase 1 mock data for the Live Calls tab.
///
/// Stands in for the admin-managed category/number list until the real
/// backend endpoint exists — see REQUIREMENTS.md §5a.
library;

import '../features/live_calls/models/call_category_model.dart';

/// Dummy list of Live Calls categories used for Phase 1 UI presentation.
final List<CallCategory> mockCallCategories = [
  const CallCategory(id: 'cat_intraday', name: 'Intraday', phoneNumber: '+911140001111'),
  const CallCategory(id: 'cat_short_term', name: 'Short Term', phoneNumber: '+911140002222'),
  const CallCategory(id: 'cat_mid_term', name: 'Mid Term', phoneNumber: '+911140003333'),
  const CallCategory(id: 'cat_long_term', name: 'Long Term', phoneNumber: '+911140004444'),
  const CallCategory(id: 'cat_forex', name: 'Forex', phoneNumber: '+911140005555'),
  const CallCategory(id: 'cat_commodity', name: 'Commodity', phoneNumber: '+911140006666'),
  const CallCategory(id: 'cat_options', name: 'Options', phoneNumber: '+911140007777'),
];
