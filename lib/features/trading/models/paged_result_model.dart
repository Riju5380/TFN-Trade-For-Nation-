/// One page of a paginated list (`GET /orders`, `/trades`,
/// `/wallet/transactions`), plus enough to know whether to ask for more.
///
/// WHY generic: all three lists share the same Laravel `meta` block, so one
/// small class serves them all and the screens' "load more" logic is the same.
class PagedResult<T> {
  /// The rows on this page, newest first.
  final List<T> items;

  /// 1-based page number of [items].
  final int currentPage;

  /// The last page number available.
  final int lastPage;

  /// Constructs a [PagedResult].
  const PagedResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
  });

  /// Builds a page from the Laravel response, mapping each row in `data`
  /// with [parseRow].
  factory PagedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> row) parseRow,
  ) {
    final meta = json['meta'];
    final rows = (json['data'] as List? ?? [])
        .map((row) => parseRow(row as Map<String, dynamic>))
        .toList();
    final current =
        meta is Map ? (meta['current_page'] as num?)?.toInt() : null;
    final last = meta is Map ? (meta['last_page'] as num?)?.toInt() : null;
    return PagedResult(
      items: rows,
      currentPage: current ?? 1,
      lastPage: last ?? 1,
    );
  }

  /// True when another page can be fetched.
  bool get hasMore => currentPage < lastPage;
}
