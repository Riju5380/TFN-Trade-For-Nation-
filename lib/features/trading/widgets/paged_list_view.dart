import 'package:flutter/material.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../providers/paged_list_notifier.dart';

/// Draws a [PagedState] as a scrolling list with every state handled:
/// first-load spinner, error with Retry, an [empty] widget, pull-to-refresh,
/// and "load more" when the user nears the bottom.
///
/// WHY shared: the order book, trades and ledger all need exactly this, so
/// each screen only supplies how one row looks ([itemBuilder]) and what to show
/// when there is nothing yet ([empty]).
class PagedListView<T> extends StatelessWidget {
  /// The paging state to draw.
  final PagedState<T> state;

  /// Reloads page 1 (pull-to-refresh and the Retry button).
  final Future<void> Function() onRefresh;

  /// Loads the next page; called when the user scrolls near the end.
  final VoidCallback onLoadMore;

  /// Builds the widget for one row.
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Shown when the list loaded fine but has no rows.
  final Widget empty;

  /// Optional widget shown above the rows (for example a filter summary).
  final Widget? header;

  /// Space around the rows. Lists under the floating nav bar pass a large
  /// bottom value (`floatingNavClearance`) so the last row can be tapped.
  final EdgeInsets padding;

  /// Space put between two rows (0 keeps the rows' own margins).
  final double rowGap;

  /// Constructs a [PagedListView].
  const PagedListView({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onLoadMore,
    required this.itemBuilder,
    required this.empty,
    this.header,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 24),
    this.rowGap = 0,
  });

  @override
  Widget build(BuildContext context) {
    // Nothing loaded yet: spinner, or the error if the first load failed.
    if (state.items.isEmpty) {
      if (state.error != null) {
        return AppInlineMessage(
          message: state.error!,
          icon: Icons.cloud_off_rounded,
          onRetry: onRefresh,
        );
      }
      if (!state.hasLoaded || state.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return RefreshIndicator(
        onRefresh: onRefresh,
        // A scrollable child is needed for pull-to-refresh to work on an
        // empty screen.
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: Column(
                children: [
                  if (header != null) header!,
                  Expanded(child: empty),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final extra = (header != null ? 1 : 0);
    final showFooter = state.isLoadingMore || state.error != null;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          // Ask for more a little before the very bottom so it feels seamless.
          if (notification.metrics.pixels >=
              notification.metrics.maxScrollExtent - 200) {
            onLoadMore();
          }
          return false;
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          itemCount: state.items.length + extra + (showFooter ? 1 : 0),
          itemBuilder: (context, index) {
            if (header != null && index == 0) return header!;
            final itemIndex = index - extra;
            if (itemIndex >= state.items.length) {
              return _Footer(
                state: state,
                // A failed page load retries that page; a failed refresh
                // retries the refresh.
                onRetry: state.hasMore ? onLoadMore : () => onRefresh(),
              );
            }
            final row = itemBuilder(context, state.items[itemIndex]);
            if (rowGap == 0) return row;
            return Padding(
                padding: EdgeInsets.only(bottom: rowGap), child: row);
          },
        ),
      ),
    );
  }
}

/// The bottom row: a spinner while the next page loads, or a small Retry when
/// loading more failed.
class _Footer extends StatelessWidget {
  final PagedState<dynamic> state;
  final VoidCallback onRetry;

  const _Footer({required this.state, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    if (state.error != null && !state.isLoadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: TextButton(
          onPressed: onRetry,
          child: Text('${state.error!} Tap to retry'),
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
