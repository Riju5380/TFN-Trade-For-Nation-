import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/haptics/haptics_provider.dart';
import '../../../core/storage/haptics_storage.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../auth/providers/auth_provider.dart';

/// Top-level Profile screen reachable from the persistent top bar icon across all tabs.
///
/// Shows the logged-in user's account info and a Logout button. Real
/// auth-gated routing (see `app_router.dart`'s `redirect`) means this screen
/// is only ever reached while [authProvider] is authenticated.
class ProfileScreen extends ConsumerWidget {
  /// Constructs a [ProfileScreen] widget.
  const ProfileScreen({super.key});

  /// Logs the current session out; the router's `redirect` sends the app
  /// back to `/login` once [authProvider]'s status flips.
  Future<void> _onLogoutPressed(BuildContext context, WidgetRef ref) async {
    await ref.read(authProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Profile'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Icon(
                  Icons.person,
                  size: 36,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              user?.name ?? 'Trader',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            if (user != null)
              Text(
                '@${user.username}',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 24),
            if (user != null) ...[
              _ProfileInfoRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: user.email),
              _ProfileInfoRow(
                  icon: Icons.phone_android_outlined,
                  label: 'Phone',
                  value: user.phoneNumber),
              const SizedBox(height: 24),
            ],
            const _ThemeModeSelector(),
            const SizedBox(height: 24),
            const _HapticsToggle(),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => _onLogoutPressed(context, ref),
              icon: const Icon(Icons.logout),
              label: const Text('Log Out'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                foregroundColor: Theme.of(context).colorScheme.error,
                side: BorderSide(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lets the user pick Light, Dark, or System default, persisted via
/// [themeModeProvider] so the choice is remembered across app restarts.
class _ThemeModeSelector extends ConsumerWidget {
  const _ThemeModeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Appearance', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(
              value: ThemeMode.system,
              label: Text('System'),
              icon: Icon(Icons.smartphone_outlined),
            ),
            ButtonSegment(
              value: ThemeMode.light,
              label: Text('Light'),
              icon: Icon(Icons.light_mode_outlined),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              label: Text('Dark'),
              icon: Icon(Icons.dark_mode_outlined),
            ),
          ],
          selected: {mode},
          onSelectionChanged: (selection) => ref
              .read(themeModeProvider.notifier)
              .setThemeMode(selection.first),
        ),
      ],
    );
  }
}

/// Lets the user pick System, On, or Off for tab-switch haptic feedback,
/// persisted via [hapticsModeProvider] — same System/Light/Dark shape as
/// [_ThemeModeSelector].
///
/// [HapticsMode.system] and [HapticsMode.on] behave identically in code —
/// see `haptics_provider.dart`'s `hapticsEnabledProvider` doc comment for
/// why — but are kept as separate options so this selector reads the same
/// as the theme one above it, rather than collapsing to a plain switch.
class _HapticsToggle extends ConsumerWidget {
  const _HapticsToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(hapticsModeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Haptic Feedback', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 2),
        Text(
          'Vibrate on tab switches',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        SegmentedButton<HapticsMode>(
          segments: const [
            ButtonSegment(
              value: HapticsMode.system,
              label: Text('System'),
              icon: Icon(Icons.smartphone_outlined),
            ),
            ButtonSegment(
              value: HapticsMode.on,
              label: Text('On'),
              icon: Icon(Icons.vibration),
            ),
            ButtonSegment(
              value: HapticsMode.off,
              label: Text('Off'),
              icon: Icon(Icons.block),
            ),
          ],
          selected: {mode},
          onSelectionChanged: (selection) => ref
              .read(hapticsModeProvider.notifier)
              .setMode(selection.first),
        ),
      ],
    );
  }
}

/// One row of account info (an icon, a label, and its value) on the Profile screen.
class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon,
              size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
