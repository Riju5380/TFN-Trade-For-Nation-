import 'package:flutter/material.dart';

/// The key of the app's root [ScaffoldMessenger].
///
/// WHY: some messages are not caused by the screen the user is looking at —
/// for example "your limit order was filled", pushed by the server while the
/// user is on another tab. A normal `ScaffoldMessenger.of(context)` needs a
/// screen's `BuildContext`; this key reaches the root messenger from anywhere
/// (providers included), so the message shows over whatever screen is open.
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Shows [text] as a snackbar on the current screen, from anywhere in the app.
///
/// Does nothing if the app has no messenger yet (for example in a test that
/// pumps a bare widget). A previous message is replaced, so a burst of events
/// shows the newest one rather than queueing up.
void showAppMessage(String text) {
  final messenger = appMessengerKey.currentState;
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
