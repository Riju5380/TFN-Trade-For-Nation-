import 'dart:async';

import 'package:flutter/widgets.dart';
import '../providers/study_activity_provider.dart';

/// Adds study time to today's total while something is being studied.
///
/// Every [interval] it adds that many seconds to [StudyActivityNotifier], but
/// only when [isStudying] is true AND the app is in the foreground — so a
/// phone left in a pocket or on the home screen does not earn study time.
/// Used by the document viewer (time a lesson document is open); the video
/// player counts its own playing time the same way.
class StudyTimeTicker with WidgetsBindingObserver {
  final StudyActivityNotifier _activity;
  final bool Function() _isStudying;

  /// How often study time is added.
  final Duration interval;

  Timer? _timer;
  bool _foreground = true;

  /// Constructs a ticker; call [start] to begin counting.
  StudyTimeTicker({
    required StudyActivityNotifier activity,
    required bool Function() isStudying,
    this.interval = const Duration(seconds: 5),
  })  : _activity = activity,
        _isStudying = isStudying;

  /// Starts counting.
  void start() {
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(interval, (_) {
      if (_foreground && _isStudying()) {
        _activity.addSeconds(interval.inSeconds);
      }
    });
  }

  /// Stops counting and saves any time not yet written.
  Future<void> stop() {
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
    return _activity.flush();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
  }
}
