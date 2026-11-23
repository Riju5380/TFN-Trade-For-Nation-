import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../../wallet/providers/paper_wallet_provider.dart';
import 'paper_trading_refresh_provider.dart';
import '../models/paged_result_model.dart';

/// Everything a paginated list screen draws: the rows so far, where the paging
/// stands, and whether a load or an error is in progress.
class PagedState<T> {
  /// Rows loaded so far, newest first.
  final List<T> items;

  /// The page number of the last page loaded (0 before the first load).
  final int page;

  /// The last page the server has.
  final int lastPage;

  /// True while page 1 is being (re)loaded. Existing [items] stay on screen so
  /// a pull-to-refresh does not blank the list.
  final bool isLoading;

  /// True while the next page is being appended.
  final bool isLoadingMore;

  /// Readable message from the last failed load, or `null`.
  final String? error;

  /// Constructs a [PagedState].
  const PagedState({
    this.items = const [],
    this.page = 0,
    this.lastPage = 1,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
  });

  /// True once the first load has finished (successfully or not).
  bool get hasLoaded => page > 0;

  /// True when another page can be requested.
  bool get hasMore => page < lastPage;

  /// Returns a copy with the given fields replaced; [clearError] wipes the
  /// message (passing `null` alone would mean "keep it").
  PagedState<T> copyWith({
    List<T>? items,
    int? page,
    int? lastPage,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
  }) {
    return PagedState<T>(
      items: items ?? this.items,
      page: page ?? this.page,
      lastPage: lastPage ?? this.lastPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Fetches one page of rows. [token] is the login token, [page] is 1-based.
typedef PageFetcher<T> = Future<PagedResult<T>> Function(
    String token, int page);

/// Loads a paginated server list one page at a time.
///
/// WHY one shared class: the order book, the trades list and the cash ledger
/// all behave the same — load page 1, pull to refresh, append more on scroll,
/// show an error with Retry, log out on a dead token. Writing that once keeps
/// each list's own provider to a few lines.
class PagedListNotifier<T> extends StateNotifier<PagedState<T>> {
  final Ref _ref;
  final PageFetcher<T> _fetch;

  /// Counts load requests so a slow, old answer can never overwrite a newer
  /// one (for example after the user pulls to refresh twice).
  int _requestId = 0;

  /// Constructs the notifier and starts loading page 1 straight away.
  PagedListNotifier(this._ref, this._fetch) : super(PagedState<T>()) {
    refresh();
    // Reload in place (rows stay on screen) whenever the trading data may have
    // changed — after a trade or a realtime order update.
    _ref.listen<int>(paperTradingRefreshProvider, (_, __) {
      if (mounted && state.hasLoaded) refresh();
    });
  }

  /// Reloads page 1, replacing the rows. The old rows stay visible meanwhile.
  Future<void> refresh() async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;
    final id = ++_requestId;
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
    );
    try {
      final result = await _fetch(token, 1);
      if (!mounted || id != _requestId) return;
      state = PagedState<T>(
        items: result.items,
        page: result.currentPage,
        lastPage: result.lastPage,
      );
    } catch (e) {
      if (!mounted || id != _requestId) return;
      await _fail(e, replacePage: true);
    }
  }

  /// Appends the next page, if there is one and nothing is already loading.
  Future<void> loadMore() async {
    if (!state.hasLoaded ||
        !state.hasMore ||
        state.isLoading ||
        state.isLoadingMore) {
      return;
    }
    final token = _ref.read(authProvider).token;
    if (token == null) return;
    final id = ++_requestId;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final result = await _fetch(token, state.page + 1);
      if (!mounted || id != _requestId) return;
      state = state.copyWith(
        items: [...state.items, ...result.items],
        page: result.currentPage,
        lastPage: result.lastPage,
        isLoadingMore: false,
      );
    } catch (e) {
      if (!mounted || id != _requestId) return;
      await _fail(e, replacePage: false);
    }
  }

  /// Changes the rows in place (for example removing a cancelled order) without
  /// a network call.
  void mutate(List<T> Function(List<T> items) change) {
    state = state.copyWith(items: change(state.items));
  }

  /// Turns a failure into state. 401 logs the user out; a missing
  /// subscription refreshes the wallet so the Market gate shows Subscribe.
  Future<void> _fail(Object error, {required bool replacePage}) async {
    var message = 'Could not reach the server. Check your connection.';
    if (error is ApiException) {
      if (error.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      if (error.body['required'] == 'paper_trading_subscription') {
        _ref.read(paperWalletProvider.notifier).load();
      }
      message = error.message;
    }
    state = state.copyWith(
      isLoading: false,
      isLoadingMore: false,
      error: message,
      // A first-load failure still counts as "loaded" so the screen shows the
      // error instead of an endless spinner.
      page: replacePage && !state.hasLoaded ? 1 : state.page,
    );
  }
}
