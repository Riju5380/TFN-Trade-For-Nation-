import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';

/// Main application widget for TFN (Trade For Nation).
///
/// Configures [MaterialApp.router] with global themes (light/dark) and wires
/// up declarative routing using [routerProvider], which gates every route on
/// the current [authProvider] session state.
class TfnApp extends ConsumerWidget {
  /// Constructs the root [TfnApp] widget.
  const TfnApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'TFN - Trade For Nation',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
