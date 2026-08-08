/// Phase 1 mock data for the Live Calls tab.
///
/// Stands in for the admin-posted message feed until the real backend
/// endpoint exists — see REQUIREMENTS.md §5a. Timestamps are relative to
/// "now" (matching the convention used in `mock_data/chat_messages.dart`)
/// so the feed always looks freshly posted whenever the app is opened.
library;

import '../features/live_calls/models/admin_message_model.dart';

/// Dummy list of admin-posted Live Calls messages used for Phase 1 UI
/// presentation.
final List<AdminMessage> mockCallMessages = [
  AdminMessage(
    id: 'msg_1',
    header: 'Market Update',
    description: 'Nifty and Sensex opened flat today amid mixed global cues. '
        'Watch IT and banking sectors for early momentum.',
    publishedAt: DateTime.now().subtract(const Duration(minutes: 20)),
  ),
  AdminMessage(
    id: 'msg_2',
    header: 'Advisory: Intraday Setup',
    description: 'Short-term traders should track resistance near recent '
        'highs before adding fresh long positions.',
    publishedAt: DateTime.now().subtract(const Duration(hours: 3)),
  ),
  AdminMessage(
    id: 'msg_3',
    header: 'Commodity Watch',
    description: 'Crude oil prices are volatile ahead of the upcoming OPEC '
        'meeting — expect wider swings this week.',
    publishedAt: DateTime.now().subtract(const Duration(hours: 26)),
  ),
  AdminMessage(
    id: 'msg_4',
    header: 'Options Strategy Note',
    description: 'Implied volatility has cooled off post-expiry, making this '
        'a good window to review existing options positions.',
    publishedAt: DateTime.now().subtract(const Duration(days: 2, hours: 4)),
  ),
];
