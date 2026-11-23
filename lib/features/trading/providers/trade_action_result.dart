/// The outcome of a user action that talks to the server (cancel an order,
/// square off a position), handed back to the screen so it can show a message.
///
/// WHY not throw: the screen only needs "did it work, and what do I tell the
/// user", and a plain result object keeps `try/catch` out of the widgets.
class TradeActionResult<T> {
  /// The server's answer on success, else `null`.
  final T? value;

  /// A readable message on failure, else `null`.
  final String? error;

  /// True when the action failed in a way that means the list on screen is
  /// out of date (for example "already filled"), so the screen should refresh.
  final bool shouldRefresh;

  /// Constructs a successful result.
  const TradeActionResult.success(this.value)
      : error = null,
        shouldRefresh = false;

  /// Constructs a failed result with a message for the user.
  const TradeActionResult.failure(this.error, {this.shouldRefresh = false})
      : value = null;

  /// True when the action worked.
  bool get isSuccess => error == null;
}
