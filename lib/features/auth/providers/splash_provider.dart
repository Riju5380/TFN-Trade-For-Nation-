import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How long the branded splash screen is held on screen before the app
/// starts restoring the saved session (and then moves on to Home or Log In).
///
/// A provider rather than a bare constant so widget tests can override it to
/// [Duration.zero] — the splash's loading bar animates forever, which would
/// otherwise stop `pumpAndSettle` from ever finishing.
final splashMinDurationProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 1500),
);
