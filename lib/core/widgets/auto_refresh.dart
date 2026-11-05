/// Shared widget: keeps a screen's data fresh without the user pulling down.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';

/// Calls [onRefresh] by itself while its [child] is on screen.
///
/// It refreshes when:
/// - every [interval] passes (a timer),
/// - the app comes back from the background, and
/// - the screen becomes visible again (e.g. back from a lesson, or the tab is
///   re-selected).
///
/// It never refreshes while the screen is hidden (another route on top, an
/// inactive tab, or the app in the background), never while a previous
/// refresh is still running, and never twice within [minGap] — so it stays
/// gentle on the server and the user's data plan.
class AutoRefresh extends StatefulWidget {
  /// The (silent) refresh to run. Errors are swallowed here: an automatic
  /// refresh must never show an error to a user who didn't ask for it.
  final Future<void> Function() onRefresh;

  /// How often to refresh while visible.
  final Duration interval;

  /// The minimum time between two refreshes, whatever triggered them.
  final Duration minGap;

  /// The screen content.
  final Widget child;

  /// Constructs an [AutoRefresh].
  const AutoRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.interval = const Duration(seconds: 60),
    this.minGap = const Duration(seconds: 15),
  });

  @override
  State<AutoRefresh> createState() => _AutoRefreshState();
}

class _AutoRefreshState extends State<AutoRefresh> with WidgetsBindingObserver {
  Timer? _timer;
  // True for [AutoRefresh.minGap] after each refresh. A Timer (not a clock
  // comparison) so it behaves under fake time in tests too.
  bool _cooling = true;
  Timer? _coolTimer;
  bool _busy = false;
  bool _wasVisible = true;
  AppLifecycleState _lifecycle = AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(widget.interval, (_) => _maybeRefresh());
    _startCooling();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _coolTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Whether this screen is currently the one the user can see.
  bool get _visible =>
      TickerMode.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = _visible;
    // Hidden -> visible: the user is back, so show fresh data.
    if (visible && !_wasVisible) _maybeRefresh();
    _wasVisible = visible;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    if (state == AppLifecycleState.resumed) _maybeRefresh();
  }

  void _startCooling() {
    _cooling = true;
    _coolTimer?.cancel();
    _coolTimer = Timer(widget.minGap, () => _cooling = false);
  }

  /// Runs [AutoRefresh.onRefresh] if the screen is visible, the app is in the
  /// foreground, nothing else is running and [AutoRefresh.minGap] has passed.
  Future<void> _maybeRefresh() async {
    if (!mounted || _busy || !_visible) return;
    if (_lifecycle != AppLifecycleState.resumed) return;
    if (_cooling) return;
    _busy = true;
    _startCooling();
    try {
      await widget.onRefresh();
    } catch (_) {
      // Silent by design — see [AutoRefresh.onRefresh].
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
