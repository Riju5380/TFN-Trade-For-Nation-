/// Phase 1 mock data for the Community Chat tab.
///
/// Stands in for the real global feed (fetched via short-interval polling
/// once the backend is ready — see REQUIREMENTS.md §3) until that logic
/// exists.
library;

import '../features/community_chat/models/chat_message_model.dart';

/// Dummy list of chat messages used for Phase 1 UI presentation.
final List<ChatMessage> mockChatMessages = [
  ChatMessage(
    id: 'chat_1',
    senderName: 'Ananya R.',
    text: 'Anyone watching Nifty today? Feels like it wants to break 24,500.',
    timestamp: DateTime.now().subtract(const Duration(minutes: 42)),
  ),
  ChatMessage(
    id: 'chat_2',
    senderName: 'Rohit M.',
    text:
        'Just placed my first virtual trade on the Forex desk, USD/INR looking steady.',
    timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
  ),
  ChatMessage(
    id: 'chat_3',
    senderName: 'Priya S.',
    text:
        'The risk management course module on stop-loss orders was really helpful.',
    timestamp: DateTime.now().subtract(const Duration(minutes: 18)),
  ),
  ChatMessage(
    id: 'chat_4',
    senderName: 'Karthik V.',
    text: 'Does anyone know when the next IPO opens for application?',
    timestamp: DateTime.now().subtract(const Duration(minutes: 6)),
  ),
];
