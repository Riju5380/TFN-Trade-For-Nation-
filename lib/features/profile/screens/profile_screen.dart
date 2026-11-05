import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/haptics/haptics_provider.dart';
import '../../../core/storage/haptics_storage.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/widgets/app_pill_switch.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../auth/providers/auth_provider.dart';
import '../../courses/providers/certificates_provider.dart';
import '../../courses/providers/courses_provider.dart';
import '../../courses/providers/my_notes_provider.dart';
import '../../shell/widgets/dynamic_top_bar.dart' show initialsOf;

/// Top-level Profile screen reachable from the persistent top bar's round
/// avatar button on every tab.
///
/// From top to bottom: an identity card (initials, name, username, a "Phone
/// verified" badge), three counts (courses, certificates, notes), shortcuts
/// to the student's learning pages, read-only account details, a change-
/// password entry, appearance and haptics preferences, help and legal pages,
/// then Log Out (with a confirmation) and a "Delete my account" link.
///
/// Real auth-gated routing (see `app_router.dart`'s `redirect`) means this
/// screen is only ever reached while [authProvider] is authenticated.
class ProfileScreen extends ConsumerWidget {
  /// Constructs a [ProfileScreen] widget.
  const ProfileScreen({super.key});

  /// Asks "Log out?" first, then logs the session out; the router's
  /// `redirect` sends the app back to `/login` once [authProvider]'s status
  /// flips.
  Future<void> _onLogoutPressed(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again to continue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Profile'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _IdentityCard(
              name: user?.name ?? 'Trader',
              username: user?.username,
              phoneVerified: user?.phoneVerifiedAt != null,
            ),
            const SizedBox(height: 14),
            const _StatsRow(),
            _Section(
              title: 'My learning',
              rows: [
                _RowData(
                  icon: Icons.sticky_note_2_outlined,
                  label: 'My notes',
                  sub: 'Everything you jotted down in lessons',
                  onTap: () => context.push('/my-notes'),
                ),
                _RowData(
                  icon: Icons.workspace_premium_outlined,
                  label: 'Certifications',
                  sub: 'Certificates you have earned',
                  onTap: () => context.push('/certifications'),
                ),
                _RowData(
                  icon: Icons.campaign_outlined,
                  label: 'Live calls',
                  sub: 'Trading calls from our team',
                  onTap: () => context.push('/live-calls'),
                ),
              ],
            ),
            if (user != null)
              _Section(
                title: 'Account',
                rows: [
                  _RowData(
                    icon: Icons.mail_outline_rounded,
                    label: 'Email',
                    sub: user.email,
                  ),
                  _RowData(
                    icon: Icons.phone_iphone_rounded,
                    label: 'Phone',
                    sub: user.phoneNumber,
                  ),
                  _RowData(
                    icon: Icons.alternate_email_rounded,
                    label: 'Username',
                    sub: '@${user.username}',
                  ),
                  _RowData(
                    icon: Icons.lock_outline_rounded,
                    label: 'Password',
                    sub: 'Change your password',
                    onTap: () => context.push('/change-password'),
                  ),
                ],
              ),
            const _SectionTitle('Preferences'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _cardDecoration(colors),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ThemeModeSelector(),
                  SizedBox(height: 20),
                  _HapticsToggle(),
                ],
              ),
            ),
            _Section(
              title: 'Help and legal',
              rows: [
                _RowData(
                  icon: Icons.support_agent_outlined,
                  label: 'Contact support',
                  sub: 'Questions or problems',
                  onTap: () => context.push('/support'),
                ),
                _RowData(
                  icon: Icons.description_outlined,
                  label: 'Terms & Conditions',
                  sub: 'The rules for using TFN',
                  // `extra: false` = read-only (no "I Agree" button).
                  onTap: () => context.push('/terms', extra: false),
                ),
                _RowData(
                  icon: Icons.shield_outlined,
                  label: 'Privacy policy',
                  sub: 'How we handle your data',
                  onTap: () => context.push('/privacy'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => _onLogoutPressed(context, ref),
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: colors.error,
                side: BorderSide(color: colors.error, width: 1.5),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                // There is no delete endpoint, so this opens a support
                // request the team can act on.
                onPressed: () => context.push('/support/new'),
                child: Text(
                  'Delete my account',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The border/fill shared by the Profile page's cards.
BoxDecoration _cardDecoration(ColorScheme colors) => BoxDecoration(
      color: colors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: colors.outlineVariant),
    );

/// The big card at the top: initials circle, name, @username and a "Phone
/// verified" badge when the phone has been OTP-verified.
class _IdentityCard extends StatelessWidget {
  final String name;
  final String? username;
  final bool phoneVerified;

  const _IdentityCard({
    required this.name,
    required this.username,
    required this.phoneVerified,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.primaryContainer, colors.surfaceContainerHigh],
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.primaryContainer,
              border: Border.all(color: colors.primary, width: 2),
            ),
            child: Text(
              initialsOf(name),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: colors.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(name,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 22)),
          if (username != null) ...[
            const SizedBox(height: 2),
            Text(
              '@$username',
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 13,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (phoneVerified) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_rounded, size: 16, color: colors.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Phone verified',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Three small tiles: how many courses, certificates and saved notes the
/// student has.
class _StatsRow extends ConsumerWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(purchasedCoursesProvider).length;
    final certificates =
        ref.watch(certificatesProvider.select((s) => s.certificates.length));
    final notes = ref.watch(myNotesProvider).maybeWhen(
          data: (groups) =>
              groups.fold<int>(0, (sum, g) => sum + g.notes.length),
          orElse: () => 0,
        );

    return Row(
      children: [
        Expanded(child: _StatTile(value: courses, label: 'Courses')),
        const SizedBox(width: 10),
        Expanded(child: _StatTile(value: certificates, label: 'Certificates')),
        const SizedBox(width: 10),
        Expanded(child: _StatTile(value: notes, label: 'Notes')),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final int value;
  final String label;

  const _StatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: _cardDecoration(colors),
      child: Column(
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 22,
              fontWeight: FontWeight.w500,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// A small uppercase heading above a group of rows.
class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          letterSpacing: 1,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// What one row of a [_Section] shows. A row with an [onTap] is a link
/// (with a chevron); one without is read-only information.
class _RowData {
  final IconData icon;
  final String label;
  final String sub;
  final VoidCallback? onTap;

  const _RowData({
    required this.icon,
    required this.label,
    required this.sub,
    this.onTap,
  });
}

/// A titled card holding a list of rows separated by hairlines.
class _Section extends StatelessWidget {
  final String title;
  final List<_RowData> rows;

  const _Section({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(title),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: _cardDecoration(colors),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(height: 1, color: colors.outlineVariant),
                _ProfileRow(data: rows[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final _RowData data;

  const _ProfileRow({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return InkWell(
      onTap: data.onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(data.icon, size: 18, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data.label,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.w500)),
                    Text(
                      data.sub,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (data.onTap != null)
                Icon(Icons.chevron_right_rounded,
                    size: 22, color: colors.onSurfaceVariant),
            ],
          ),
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
        Text('Appearance',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(
          'Choose how TFN looks',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        AppPillSwitch<ThemeMode>(
          options: const [
            AppPillOption(ThemeMode.system, 'System'),
            AppPillOption(ThemeMode.light, 'Light'),
            AppPillOption(ThemeMode.dark, 'Dark'),
          ],
          selected: mode,
          onChanged: (value) =>
              ref.read(themeModeProvider.notifier).setThemeMode(value),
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
        Text('Haptic feedback',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(
          'A light tap when you switch tabs',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        AppPillSwitch<HapticsMode>(
          options: const [
            AppPillOption(HapticsMode.system, 'System'),
            AppPillOption(HapticsMode.on, 'On'),
            AppPillOption(HapticsMode.off, 'Off'),
          ],
          selected: mode,
          onChanged: (value) =>
              ref.read(hapticsModeProvider.notifier).setMode(value),
        ),
      ],
    );
  }
}
