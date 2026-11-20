/// Counts study time while a lesson is genuinely being studied.
library;

import 'dart:async';
import 'package:flutter/widgets.dart';
import 'providers/study_provider.dart';

/// Adds study time to the [StudyNotifier] — but only while the lesson is
/// actually being studied.
///
/// A video screen calls [setActive] with `true` while the video is playing
/// and `false` when it pauses; a document screen sets it `true` for as long
/// as the document is open. Time also stops while the app is in the
/// background, so the streak can't be earned by leaving the phone locked.
///
/// Time is added every few seconds (not every second) to keep Home from
/// rebuilding constantly, and the leftover is added when studying stops.
class StudySession with WidgetsBindingObserver {
  final StudyNotifier _notifier;
  final DateTime Function() _clock;

  /// How often the running total is pushed to the notifier.
  static const Duration _flushEvery = Duration(seconds: 5);

  Timer? _timer;
  bool _wanted = false;
  bool _appActive = true;

  /// When time was last added; counting resumes from here.
  DateTime? _since;

  /// Starts watching the app lifecycle. [clock] defaults to the real time.
  StudySession(this._notifier, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
  }

  /// Says whether the lesson is being studied right now.
  void setActive(bool active) {
    _wanted = active;
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _sync();
  }

  /// Starts or stops the clock to match [_wanted] and [_appActive].
  void _sync() {
    final shouldRun = _wanted && _appActive;
    if (shouldRun && _timer == null) {
      _since = _clock();
      _timer = Timer.periodic(_flushEvery, (_) => _flush());
    } else if (!shouldRun && _timer != null) {
      _flush();
      _timer?.cancel();
      _timer = null;
      _since = null;
    }
  }

  /// Adds the whole seconds studied since the last flush. The fractional
  /// remainder stays in [_since] so no time is lost between flushes.
  void _flush() {
    final since = _since;
    if (since == null) return;
    final seconds = _clock().difference(since).inSeconds;
    if (seconds <= 0) return;
    _since = since.add(Duration(seconds: seconds));
    _notifier.addStudySeconds(seconds);
  }

  /// Stops counting and releases the lifecycle listener. Call from the
  /// owning screen's `dispose`.
  ///
  /// The last few seconds of study are added to the notifier in a microtask,
  /// *after* the current teardown finishes. Changing provider state while
  /// Flutter is still unmounting a screen makes listening widgets throw
  /// ("widget tree is locked"), and that error would abort the rest of the
  /// owning screen's `dispose` — which is how a video player once kept
  /// playing after its screen was closed.
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _wanted = false;

    final since = _since;
    _timer?.cancel();
    _timer = null;
    _since = null;
    if (since == null) return;

    final seconds = _clock().difference(since).inSeconds;
    if (seconds > 0) {
      scheduleMicrotask(() => _notifier.addStudySeconds(seconds));
    }
  }
}
