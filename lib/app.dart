import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'core/widgets/app_messenger.dart';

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
      // Lets providers show a message over any screen (for example "your limit
      // order was filled" arriving while the user is on another tab).
      scaffoldMessengerKey: appMessengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      // Respect the phone's font-size setting, but only within a sensible
      // range: below 0.9 text gets unreadably small, and above 1.3 the
      // fixed-size pieces (nav bar, buttons, tiles) start to clip. Within the
      // range, users who need larger text still get it.
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: mediaQuery.textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.3,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
