import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/icons/tfn_icons.dart';
import '../../live_calls/providers/live_calls_provider.dart';

/// The four quick-action cards on Home in a 2x2 grid: Live calls, Community,
/// My notes and Certificates.
///
/// Live calls is the highlighted card (green tint and border) and shows a
/// saffron "NEW" tag while a realtime call has arrived that the student has
/// not opened yet.
class HomeQuickActions extends ConsumerWidget {
  /// Constructs a [HomeQuickActions].
  const HomeQuickActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watching this on Home (which stays mounted for the whole session) is
    // what keeps the Live Calls realtime socket alive on every tab, so the
    // NEW tag can appear no matter where the student is.
    final hasUnseenLiveCall =
        ref.watch(liveCallsProvider.select((s) => s.hasUnseenCall));

    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;

    // One colour family per purpose, all drawn from the TFN logo's rim:
    // saffron = live and urgent, green = community, blue = notes (calm,
    // writing), gold = certificates (achievement).
    final live = HomeActionTone(
        colors.secondary, colors.secondaryContainer, colors.onSecondary);
    final community = HomeActionTone(
        colors.primary, colors.primaryContainer, colors.onPrimary);
    final notes = dark
        ? const HomeActionTone(
            Color(0xFF5BB5D6), Color(0xFF12303B), Color(0xFF06222C))
        : const HomeActionTone(
            Color(0xFF1F6F8B), Color(0xFFD6ECF3), Color(0xFFFFFFFF));
    final certificates = HomeActionTone(
        colors.tertiary, colors.tertiaryContainer, colors.onTertiary);

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: HomeActionCard(
                  shape: TfnIcons.liveCalls,
                  label: 'Live calls',
                  subtitle: 'Expert calls',
                  tone: live,
                  showNew: hasUnseenLiveCall,
                  onTap: () => context.push('/live-calls'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HomeActionCard(
                  shape: TfnIcons.chat,
                  label: 'Community',
                  subtitle: 'Join the chat',
                  tone: community,
                  onTap: () => context.go('/community-chat'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: HomeActionCard(
                  shape: TfnIcons.notes,
                  label: 'My notes',
                  subtitle: 'Your lesson notes',
                  tone: notes,
                  onTap: () => context.push('/my-notes'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HomeActionCard(
                  shape: TfnIcons.certificate,
                  label: 'Certificates',
                  subtitle: 'Earned so far',
                  tone: certificates,
                  onTap: () => context.push('/certifications'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A quick-action card's colour family: a strong [accent] (icon tile, border, rings), a
/// soft [container] tint for the background, and [onAccent] for the icon
/// drawn on the accent.
class HomeActionTone {
  final Color accent;
  final Color container;
  final Color onAccent;

  const HomeActionTone(this.accent, this.container, this.onAccent);
}

/// One quick-action card: an icon tile, a title and a one-line hint, with
/// soft rings in the corner.
class HomeActionCard extends StatelessWidget {
  /// The icon to draw.
  final TfnIconShape shape;

  /// The card title.
  final String label;

  /// The grey hint line under the title.
  final String subtitle;

  /// The card's colour family (background tint, border, icon tile).
  final HomeActionTone tone;

  /// Whether to show the saffron "NEW" tag.
  final bool showNew;

  /// Called when the card is tapped.
  final VoidCallback onTap;

  /// Constructs a [HomeActionCard].
  const HomeActionCard({
    super.key,
    required this.shape,
    required this.label,
    required this.subtitle,
    required this.onTap,
    required this.tone,
    this.showNew = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tone.accent.withValues(alpha: 0.5)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [tone.container, colors.surfaceContainerLowest],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Positioned(
                  right: -34,
                  bottom: -40,
                  child: CustomPaint(
                    size: const Size.square(120),
                    painter: _CornerRings(tone.accent),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: tone.accent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: TfnIcon(
                                shape,
                                size: 24,
                                active: true,
                                color: tone.onAccent,
                              ),
                            ),
                          ),
                          if (showNew)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: colors.secondary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: colors.onSecondary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'NEW',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: colors.onSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            Icon(Icons.chevron_right_rounded,
                                size: 20, color: tone.accent),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Two faint rings drawn in a card's lower-right corner.
class _CornerRings extends CustomPainter {
  final Color color;

  const _CornerRings(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 30, paint..color = color.withValues(alpha: 0.2));
    canvas.drawCircle(center, 48, paint..color = color.withValues(alpha: 0.13));
  }

  @override
  bool shouldRepaint(_CornerRings old) => old.color != color;
}
