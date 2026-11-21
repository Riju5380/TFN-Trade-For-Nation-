import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/providers/auth_provider.dart';

/// The round profile button at the top bar's right edge: the user's
/// initials inside a green-outlined light-green circle. Tapping opens the
/// Profile screen.
///
/// Why initials: the backend has no profile picture, and initials give the
/// bar a personal touch without any image loading.
class TopBarAvatar extends ConsumerWidget {
  /// Constructs a [TopBarAvatar].
  const TopBarAvatar({super.key});

  /// Builds up to two upper-case initials from [name] ("Archisman Saha" ->
  /// "AS"). Falls back to a person icon marker `?` for an empty name.
  static String initialsOf(String? name) {
    final parts = (name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final name = ref.watch(authProvider.select((s) => s.user?.name));

    return Semantics(
      button: true,
      label: 'Profile',
      child: Tooltip(
        message: 'Profile',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.push('/profile'),
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primaryContainer,
              border: Border.all(color: scheme.primary, width: 1.5),
            ),
            child: Text(
              initialsOf(name),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
