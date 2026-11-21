import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/haptics/haptics_provider.dart';
import '../../../core/storage/haptics_storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_section_label.dart';
import '../../../core/widgets/tfn_segmented_toggle.dart';
import '../../auth/providers/auth_provider.dart';
import '../../courses/providers/certificates_provider.dart';
import '../../courses/providers/courses_provider.dart';
import '../../notes/providers/notes_provider.dart';
import '../../shell/widgets/top_bar_avatar.dart';
import '../widgets/profile_widgets.dart';

/// Top-level Profile screen reachable from the avatar in the top bar.
///
/// From top to bottom: the profile card (initials, name, @username, "Phone
/// verified"), three stat tiles (courses, certificates, notes), then grouped
/// sections — My learning, Account, Preferences (appearance and haptics),
/// Help and legal — and finally Log out and Delete my account. Real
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

  /// Explains how to delete an account. The backend has no self-service
  /// deletion endpoint, so this sends the user to Support instead of
  /// pretending to delete anything.
  void _onDeleteAccountPressed(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'Account deletion is handled by our support team. Contact support '
          'and tell us you would like your account and data removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.push('/support/new');
            },
            child: const Text('Contact support'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = ref.watch(authProvider).user;

    final courseCount = ref.watch(purchasedCoursesProvider).length;
    final certificateCount = ref.watch(certificatesProvider.select(
        (s) => s.certificates.where((c) => c.status != 'rejected').length));
    final noteCount = ref.watch(notesCountProvider);

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Profile'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        children: [
          // Profile card.
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: scheme.outlineVariant),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.primaryContainer.withValues(alpha: 0.8),
                  scheme.tertiaryContainer.withValues(alpha: 0.4),
                ],
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 104,
                  height: 104,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.primaryContainer,
                    border: Border.all(color: scheme.primary, width: 2.5),
                  ),
                  child: Text(
                    TopBarAvatar.initialsOf(user?.name),
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  user?.name ?? 'Trader',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                if (user != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '@${user.username}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.w400,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (user?.phoneVerifiedAt != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_rounded,
                            size: 20, color: scheme.onPrimaryContainer),
                        const SizedBox(width: 8),
                        Text(
                          'Phone verified',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onPrimaryContainer,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Stat tiles.
          Row(
            children: [
              Expanded(
                  child: ProfileStatTile(value: courseCount, label: 'Courses')),
              const SizedBox(width: 12),
              Expanded(
                child: ProfileStatTile(
                    value: certificateCount, label: 'Certificates'),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: ProfileStatTile(value: noteCount, label: 'Notes')),
            ],
          ),

          const TfnSectionLabel('My learning'),
          ProfileGroup(
            children: [
              ProfileRow(
                icon: Icons.sticky_note_2_outlined,
                title: 'My notes',
                subtitle: 'Everything you jotted down in lessons',
                onTap: () => context.push('/my-notes'),
              ),
              ProfileRow(
                icon: Icons.workspace_premium_outlined,
                title: 'Certifications',
                subtitle: 'Certificates you have earned',
                onTap: () => context.push('/certifications'),
              ),
              ProfileRow(
                icon: Icons.campaign_outlined,
                title: 'Live calls',
                subtitle: 'Trading calls from our team',
                onTap: () => context.push('/live-calls'),
              ),
            ],
          ),

          const TfnSectionLabel('Account'),
          ProfileGroup(
            children: [
              ProfileRow(
                icon: Icons.mail_outline_rounded,
                title: 'Email',
                subtitle: user?.email ?? '—',
              ),
              ProfileRow(
                icon: Icons.smartphone_rounded,
                title: 'Phone',
                subtitle: user?.phoneNumber ?? '—',
              ),
              ProfileRow(
                icon: Icons.alternate_email_rounded,
                title: 'Username',
                subtitle: user == null ? '—' : '@${user.username}',
              ),
              ProfileRow(
                icon: Icons.lock_outline_rounded,
                title: 'Password',
                subtitle: 'Change your password',
                // Uses the existing phone-OTP reset flow: the backend has no
                // separate "change password while logged in" endpoint.
                onTap: () => context.push('/forgot-password'),
              ),
            ],
          ),

          const TfnSectionLabel('Preferences'),
          const _PreferencesCard(),

          const TfnSectionLabel('Help and legal'),
          ProfileGroup(
            children: [
              ProfileRow(
                icon: Icons.headset_mic_outlined,
                title: 'Contact support',
                subtitle: 'Questions or problems',
                onTap: () => context.push('/support'),
              ),
              ProfileRow(
                icon: Icons.description_outlined,
                title: 'Terms & Conditions',
                subtitle: 'The rules for using TFN',
                onTap: () => context.push('/terms'),
              ),
              ProfileRow(
                icon: Icons.shield_outlined,
                title: 'Privacy policy',
                subtitle: 'How we handle your data',
                onTap: () => context.push('/privacy'),
              ),
            ],
          ),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _onLogoutPressed(context, ref),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Log out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.error,
                side: BorderSide(color: scheme.error, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => _onDeleteAccountPressed(context),
              child: Text(
                'Delete my account',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Preferences card: the Appearance (System/Light/Dark) selector and the
/// Haptic feedback (System/On/Off) selector.
///
/// Appearance is persisted via [themeModeProvider]; haptics via
/// [hapticsModeProvider]. [HapticsMode.system] and [HapticsMode.on] behave
/// identically in code — see `haptics_provider.dart`'s
/// `hapticsEnabledProvider` doc comment for why — but are separate options so
/// the two selectors read the same.
class _PreferencesCard extends ConsumerWidget {
  const _PreferencesCard();

  /// Titles a selector with a bold heading and a grey hint line.
  Widget _heading(BuildContext context, String title, String hint) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(
          hint,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final hapticsMode = ref.watch(hapticsModeProvider);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(context, 'Appearance', 'Choose how TFN looks'),
          TfnSegmentedToggle(
            labels: const ['System', 'Light', 'Dark'],
            selectedIndex: ThemeMode.values.indexOf(themeMode),
            onChanged: (index) => ref
                .read(themeModeProvider.notifier)
                .setThemeMode(ThemeMode.values[index]),
          ),
          const SizedBox(height: 24),
          _heading(
              context, 'Haptic feedback', 'A light tap when you switch tabs'),
          TfnSegmentedToggle(
            labels: const ['System', 'On', 'Off'],
            selectedIndex: HapticsMode.values.indexOf(hapticsMode),
            onChanged: (index) => ref
                .read(hapticsModeProvider.notifier)
                .setMode(HapticsMode.values[index]),
          ),
        ],
      ),
    );
  }
}
