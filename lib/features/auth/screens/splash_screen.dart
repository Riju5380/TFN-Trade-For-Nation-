/// Splash screen shown while restoring a persisted session on app launch.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../providers/splash_provider.dart';

/// Branded launch screen: large TFN emblem, app name, tagline, a slim
/// loading bar and the company line, as in the approved redesign.
///
/// Triggers [AuthNotifier.restoreSession] once, then the router's `redirect`
/// (see `app_router.dart`) sends the app to `/home` or `/login` once
/// [AuthState.status] leaves [AuthStatus.unknown]. The restore only starts
/// after [splashMinDurationProvider] (about 1.5 seconds), so the branded screen
/// is actually seen instead of flashing past.
class SplashScreen extends ConsumerStatefulWidget {
  /// Constructs a [SplashScreen].
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Hold the splash for its minimum time first. The router only leaves
    // /splash once restoreSession() resolves the auth status, so delaying the
    // restore is what keeps this screen up.
    final minDuration = ref.read(splashMinDurationProvider);
    if (minDuration == Duration.zero) {
      // No hold (tests): restore right away, without leaving a timer behind.
      ref.read(authProvider.notifier).restoreSession();
      return;
    }
    Future<void>.delayed(minDuration).then((_) {
      if (mounted) ref.read(authProvider.notifier).restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        // Full width, so the column's centered children are centered on the
        // screen — a bare Column only shrinks to its widest child and would
        // sit against the left edge.
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/tfn_logo.png',
                      width: 168,
                      height: 168,
                      fit: BoxFit.contain,
                      semanticLabel: 'Trade For Nation logo',
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Trade For Nation',
                      style: theme.textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Learn markets. Trade with confidence.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 120,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    color: colors.primary,
                    backgroundColor: colors.outlineVariant,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'TFN Educare Technologies Pvt. Ltd.',
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}
