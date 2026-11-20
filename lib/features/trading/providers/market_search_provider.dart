import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the current search query typed into the Market tab's shared search
/// bar (see REQUIREMENTS.md §2b).
///
/// Watched by the Watchlist/Futures/Options/Commodity screens so each one
/// filters its own instrument list by symbol or name as the user types,
/// without the search bar needing to know which segment is active.
final marketSearchQueryProvider = StateProvider<String>((ref) => '');
