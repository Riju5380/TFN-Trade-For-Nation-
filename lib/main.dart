import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

/// Entry point of the TFN (Trade For Nation) application.
///
/// Initializes Flutter bindings and wraps the root application widget in a
/// [ProviderScope] so that Riverpod state management is available throughout
/// the widget tree.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: TfnApp(),
    ),
  );
}
