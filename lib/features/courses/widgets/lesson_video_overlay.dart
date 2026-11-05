import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/lesson_note_model.dart';

/// The controls drawn on top of the lesson video: back button, play/pause,
/// 10-second skips, a seek bar with note markers, the clock, playback speed
/// and fullscreen.
///
/// Video chrome stays dark in both light and dark app themes (as on every
/// video app), so it uses fixed white-on-black colors; only the play button
/// and progress use the brand green from the theme. Showing/hiding it is the
/// parent's job (it wraps this in a fade).
class LessonVideoOverlay extends StatefulWidget {
  /// The controller being played and controlled.
  final VideoPlayerController controller;

  /// Notes for this lesson; each is drawn as a saffron marker on the seek bar.
  final List<LessonNote> notes;

  /// Current playback speed, shown on the speed chip (e.g. `1.25`).
  final double speed;

  /// Whether the player is currently fullscreen (changes the icon, and shows
  /// the title in the top bar).
  final bool isFullscreen;

  /// Lesson title, shown in the top bar while fullscreen.
  final String title;

  /// Called when the back arrow is tapped.
  final VoidCallback onBack;

  /// Called when the fullscreen button is tapped.
  final VoidCallback onToggleFullscreen;

  /// Called when the speed chip is tapped.
  final VoidCallback onSpeedTap;

  /// Called after any tap on the controls, so the parent can restart its
  /// auto-hide timer.
  final VoidCallback onInteraction;

  /// Color of the played part of the seek bar. `null` = the brand green;
  /// premium courses pass gold.
  final Color? accentColor;

  /// Constructs a [LessonVideoOverlay].
  const LessonVideoOverlay({
    super.key,
    required this.controller,
    required this.notes,
    required this.speed,
    required this.isFullscreen,
    required this.title,
    required this.onBack,
    required this.onToggleFullscreen,
    required this.onSpeedTap,
    required this.onInteraction,
    this.accentColor,
  });

  @override
  State<LessonVideoOverlay> createState() => _LessonVideoOverlayState();
}

class _LessonVideoOverlayState extends State<LessonVideoOverlay> {
  /// While the user drags the seek bar, the position they are dragging to
  /// (so the thumb follows the finger before the actual seek happens).
  double? _dragMs;

  /// Jumps [delta] forward or back, clamped to the video's length.
  void _skip(Duration delta) {
    final value = widget.controller.value;
    final target = value.position + delta;
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > value.duration ? value.duration : target);
    widget.controller.seekTo(clamped);
    widget.onInteraction();
  }

  /// Toggles between playing and paused.
  void _togglePlay() {
    final controller = widget.controller;
    controller.value.isPlaying ? controller.pause() : controller.play();
    widget.onInteraction();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final durationMs = value.duration.inMilliseconds;
        final positionMs = value.position.inMilliseconds.clamp(0, durationMs);
        final shownMs = (_dragMs ?? positionMs.toDouble())
            .clamp(0, durationMs.toDouble() == 0 ? 1 : durationMs.toDouble());

        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xAA000000), Color(0x00000000), Color(0xCC000000)],
              stops: [0, 0.45, 1],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                // Top bar
                Positioned(
                  left: 4,
                  right: 4,
                  top: 0,
                  child: Row(
                    children: [
                      _RoundIconButton(
                        icon: Icons.arrow_back_rounded,
                        label: widget.isFullscreen ? 'Exit fullscreen' : 'Back',
                        onTap: widget.onBack,
                      ),
                      if (widget.isFullscreen)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Centre transport controls
                Center(
                  child: value.isBuffering
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SkipButton(
                              icon: Icons.replay_10_rounded,
                              label: 'Back 10 seconds',
                              onTap: () => _skip(const Duration(seconds: -10)),
                            ),
                            const SizedBox(width: 20),
                            _GlassPlayButton(
                              isPlaying: value.isPlaying,
                              onTap: _togglePlay,
                            ),
                            const SizedBox(width: 20),
                            _SkipButton(
                              icon: Icons.forward_10_rounded,
                              label: 'Forward 10 seconds',
                              onTap: () => _skip(const Duration(seconds: 10)),
                            ),
                          ],
                        ),
                ),

                // Bottom: seek bar + clock + speed + fullscreen
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 4,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SeekBar(
                        accent: widget.accentColor,
                        valueMs: shownMs.toDouble(),
                        durationMs: durationMs,
                        bufferedMs: value.buffered.isEmpty
                            ? 0
                            : value.buffered.last.end.inMilliseconds,
                        notes: widget.notes,
                        onChanged: (ms) {
                          setState(() => _dragMs = ms);
                          widget.onInteraction();
                        },
                        onChangeEnd: (ms) {
                          widget.controller
                              .seekTo(Duration(milliseconds: ms.round()));
                          setState(() => _dragMs = null);
                        },
                      ),
                      Row(
                        children: [
                          Text(
                            '${formatClock(Duration(milliseconds: shownMs.round()))}'
                            ' / ${formatClock(value.duration)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontFamily: 'JetBrainsMono',
                            ),
                          ),
                          const Spacer(),
                          _ChipButton(
                            label: '${_speedLabel(widget.speed)}x',
                            semantics: 'Playback speed',
                            onTap: widget.onSpeedTap,
                          ),
                          const SizedBox(width: 8),
                          _RoundIconButton(
                            icon: widget.isFullscreen
                                ? Icons.fullscreen_exit_rounded
                                : Icons.fullscreen_rounded,
                            label: widget.isFullscreen
                                ? 'Exit fullscreen'
                                : 'Fullscreen',
                            size: 36,
                            onTap: widget.onToggleFullscreen,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// `1.0` -> `1`, `1.25` -> `1.25`, `0.5` -> `0.5`.
  String _speedLabel(double speed) =>
      speed == speed.roundToDouble() ? speed.toInt().toString() : '$speed';
}

/// Seek bar with a buffered portion and a saffron marker for each note.
class _SeekBar extends StatelessWidget {
  final Color? accent;
  final double valueMs;
  final int durationMs;
  final int bufferedMs;
  final List<LessonNote> notes;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  const _SeekBar({
    required this.accent,
    required this.valueMs,
    required this.durationMs,
    required this.bufferedMs,
    required this.notes,
    required this.onChanged,
    required this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final max = durationMs <= 0 ? 1.0 : durationMs.toDouble();

    return SizedBox(
      height: 28,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The Slider keeps 12px of padding either side for its thumb.
          const inset = 12.0;
          final trackWidth = constraints.maxWidth - inset * 2;

          return Stack(
            alignment: Alignment.center,
            children: [
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: accent ?? colors.primary,
                  inactiveTrackColor: Colors.white24,
                  secondaryActiveTrackColor: Colors.white38,
                  thumbColor: Colors.white,
                  overlayColor: Colors.white24,
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 7),
                  overlayShape:
                      const RoundSliderOverlayShape(overlayRadius: 14),
                ),
                child: Slider(
                  value: valueMs.clamp(0, max),
                  max: max,
                  secondaryTrackValue:
                      bufferedMs.clamp(0, max.toInt()).toDouble(),
                  onChanged: onChanged,
                  onChangeEnd: onChangeEnd,
                ),
              ),
              if (durationMs > 0)
                for (final note in notes)
                  Positioned(
                    left:
                        inset + trackWidth * (note.positionMs / durationMs) - 4,
                    top: 0,
                    child: IgnorePointer(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colors.secondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

/// Compact frosted-glass play/pause button: a translucent blurred circle
/// with a thin light border and a white icon, so it sits quietly on top of
/// the picture instead of covering it with a big solid disc.
class _GlassPlayButton extends StatelessWidget {
  final bool isPlaying;
  final VoidCallback onTap;

  const _GlassPlayButton({required this.isPlaying, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isPlaying ? 'Pause' : 'Play',
      child: GestureDetector(
        onTap: onTap,
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0x38FFFFFF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x66FFFFFF)),
              ),
              child: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 30,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A plain white skip icon (no background), with a 48px tap area.
class _SkipButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SkipButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(
            icon,
            size: 30,
            color: Colors.white,
            shadows: const [Shadow(blurRadius: 6, color: Color(0x66000000))],
          ),
        ),
      ),
    );
  }
}

/// Dark translucent circular icon button (44px minimum touch target).
class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;

  const _RoundIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    // Keep the tap area at least 44px even when the visual is smaller.
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size < 44 ? 44 : size,
          height: size < 44 ? 44 : size,
          child: Center(
            child: Container(
              width: size,
              height: size,
              decoration: const BoxDecoration(
                color: Color(0x8A000000),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: size * 0.55),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small outlined text chip used for the speed button.
class _ChipButton extends StatelessWidget {
  final String label;
  final String semantics;
  final VoidCallback onTap;

  const _ChipButton({
    required this.label,
    required this.semantics,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantics,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white54),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontFamily: 'JetBrainsMono',
            ),
          ),
        ),
      ),
    );
  }
}
