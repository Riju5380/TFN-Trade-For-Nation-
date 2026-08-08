/// Splash screen shown while restoring a persisted session on app launch.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';

/// Triggers [AuthNotifier.restoreSession] once, then the router's `redirect`
/// (see `app_router.dart`) sends the app to `/home` or `/login` once
/// [AuthState.status] leaves [AuthStatus.unknown].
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
    ref.read(authProvider.notifier).restoreSession();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
