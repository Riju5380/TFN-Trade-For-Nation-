import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// The Home header: a small time-of-day greeting, the user's first name in
/// large type, and the streak chip (flame + number) on the right.
class HomeGreeting extends StatelessWidget {
  /// The user's full name (only the first word is shown).
  final String fullName;

  /// Current study streak in days, shown in the chip.
  final int streak;

  /// The hour (0-23) the greeting is for. Defaults to the current hour;
  /// passed in by tests to get a predictable greeting.
  final int? hour;

  /// Constructs a [HomeGreeting].
  const HomeGreeting({
    super.key,
    required this.fullName,
    required this.streak,
    this.hour,
  });

  /// "Good morning" / "Good afternoon" / "Good evening" / "Good night" for
  /// the given [hour] (0-23).
  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    if (hour < 21) return 'Good evening';
    return 'Good night';
  }

  /// The first word of [fullName], or "Trader" if the name is empty.
  static String firstNameOf(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.first.isEmpty ? 'Trader' : parts.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final greeting = greetingForHour(hour ?? DateTime.now().hour);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                firstNameOf(fullName),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          label: '$streak day streak',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 24,
                  color:
                      streak > 0 ? scheme.secondary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  '$streak',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
