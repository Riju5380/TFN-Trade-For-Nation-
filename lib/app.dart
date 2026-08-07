import 'package:flutter/material.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

/// Main application widget for TFN (Trade For Nation).
///
/// Configures [MaterialApp.router] with global themes (light/dark) and wires
/// up declarative routing using [appRouter].
class TfnApp extends StatelessWidget {
  /// Constructs the root [TfnApp] widget.
  const TfnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'TFN - Trade For Nation',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
