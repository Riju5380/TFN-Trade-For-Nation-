import 'package:flutter/material.dart';
import 'core/router/app_router.dart';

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
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5),
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5),
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
    );
  }
}
