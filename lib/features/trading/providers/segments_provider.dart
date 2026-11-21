import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/segment_status_model.dart';
import '../repository/segments_repository.dart';
import 'market_tab_provider.dart';

/// What the Market screen knows about the server's segments.
class SegmentsState {
  /// The last `/segments` answer, or `null` before the first success.
  final SegmentsInfo? info;

  /// True while a fetch is running.
  final bool isLoading;

  /// Message from the last failed fetch, or `null`.
  final String? error;

  /// Constructs a [SegmentsState].
  const SegmentsState({this.info, this.isLoading = false, this.error});
}

/// Loads `GET /paper-trading/segments` and keeps the result.
class SegmentsNotifier extends StateNotifier<SegmentsState> {
  final SegmentsRepository _repository;
  final Ref _ref;

  /// Constructs the notifier. The provider below calls [load] right after.
  SegmentsNotifier(this._repository, this._ref) : super(const SegmentsState());

  /// Fetches the segment list. A failure keeps the previous list (so a brief
  /// network blip does not make tabs vanish) and records [SegmentsState.error].
  ///
  /// Phase 1 plan: refetch on open, on app resume and every few minutes while
  /// visible. For now it loads on open and via [load] from a Retry; the
  /// resume/interval refresh is a follow-up.
  Future<void> load() async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = SegmentsState(info: state.info, isLoading: true);
    try {
      final info = await _repository.fetchSegments(token: token);
      if (!mounted) return;
      state = SegmentsState(info: info);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      state = SegmentsState(info: state.info, error: e.message);
    } catch (_) {
      if (!mounted) return;
      state = SegmentsState(
        info: state.info,
        error: 'Could not reach the server. Check your connection.',
      );
    }
  }
}

/// Provider exposing the [SegmentsState]. Watches the auth token so a new
/// login starts from a clean state, then loads straight away.
final segmentsProvider =
    StateNotifierProvider<SegmentsNotifier, SegmentsState>((ref) {
  ref.watch(authProvider.select((auth) => auth.token));
  final notifier = SegmentsNotifier(ref.watch(segmentsRepositoryProvider), ref);
  notifier.load();
  return notifier;
});

/// The Market tabs to show, in order: Watchlist always, then each segment the
/// server has switched on (README rule 4: "show a segment tab only when
/// `/segments` says `enabled: true`").
///
/// Until the first successful load — or if it failed — only Watchlist shows,
/// so a tab never appears that the server has not approved.
final enabledMarketTabsProvider = Provider<List<MarketTabKey>>((ref) {
  final info = ref.watch(segmentsProvider).info;
  return [
    MarketTabKey.watchlist,
    for (final tab in MarketTabKey.values)
      if (tab.segmentKey != null &&
          (info?.byKey(tab.segmentKey!)?.enabled ?? false))
        tab,
  ];
});
