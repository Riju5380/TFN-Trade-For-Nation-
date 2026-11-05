import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';

/// Confirmation shown after a successful password reset.
///
/// Replaces the old "snackbar on the Login screen" so the user gets a clear
/// finish to the Forgot Password flow, per the approved redesign. Its only
/// action sends them back to Log In. The `/password-updated` route is public
/// (see `app_router.dart`) because the user is still logged out here.
class PasswordUpdatedScreen extends ConsumerStatefulWidget {
  /// Constructs a [PasswordUpdatedScreen].
  const PasswordUpdatedScreen({super.key});

  @override
  ConsumerState<PasswordUpdatedScreen> createState() =>
      _PasswordUpdatedScreenState();
}

class _PasswordUpdatedScreenState extends ConsumerState<PasswordUpdatedScreen> {
  @override
  void initState() {
    super.initState();
    // A password changed from Profile (while signed in) ends the session, so
    // the old password's login cannot linger: the user logs in again with
    // the new one. After the logged-out Forgot password flow this is a no-op.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(authProvider).status == AuthStatus.authenticated) {
        ref.read(authProvider.notifier).logout();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.primaryContainer,
                          border: Border.all(color: colors.primary, width: 2),
                        ),
                        child: Icon(Icons.check_rounded,
                            size: 52, color: colors.primary),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Password updated',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineLarge
                            ?.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: Text(
                          'Your password has been reset. Log in with your new '
                          'password to pick up where you left off.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () => context.go('/login'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Text('Back to log in'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
