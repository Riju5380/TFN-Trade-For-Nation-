import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../../core/theme/app_theme.dart';
import '../../notes/models/note.dart';
import '../lesson_player_logic.dart';

/// The on-screen controls drawn over the lesson video: a back button (and the
/// lesson title in fullscreen), rewind / play-pause / forward in the middle,
/// and at the bottom a gold seek bar, the time, a speed chip and a fullscreen
/// button.
///
/// The controls fade in and out; the screen owns [visible] and the auto-hide
/// timer, and this widget calls [onInteraction] on every tap so the timer can
/// restart. All state of the video itself is read from [controller].
class LessonVideoControls extends StatefulWidget {
  /// The video being controlled.
  final VideoPlayerController controller;

  /// Whether the controls are currently shown.
  final bool visible;

  /// Whether the player is in fullscreen (landscape) mode.
  final bool fullscreen;

  /// The lesson title, shown at the top in fullscreen.
  final String title;

  /// The current playback speed, shown on the speed chip.
  final double speed;

  /// Called when the back arrow is pressed.
  final VoidCallback onBack;

  /// Called when the fullscreen button is pressed.
  final VoidCallback onToggleFullscreen;

  /// Called when the speed chip is pressed.
  final VoidCallback onSpeed;

  /// Called after any control is used, so the auto-hide timer can restart.
  final VoidCallback onInteraction;

  /// Constructs a [LessonVideoControls].
  const LessonVideoControls({
    super.key,
    required this.controller,
    required this.visible,
    required this.fullscreen,
    required this.title,
    required this.speed,
    required this.onBack,
    required this.onToggleFullscreen,
    required this.onSpeed,
    required this.onInteraction,
  });

  @override
  State<LessonVideoControls> createState() => _LessonVideoControlsState();
}

class _LessonVideoControlsState extends State<LessonVideoControls> {
  /// While the user drags the seek bar, the position they are dragging to (in
  /// milliseconds). `null` when not dragging.
  double? _dragMs;

  VideoPlayerController get _controller => widget.controller;

  /// Jumps [seconds] forward (positive) or back (negative), staying inside
  /// the video.
  void _skip(int seconds) {
    final value = _controller.value;
    final target = value.position + Duration(seconds: seconds);
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > value.duration ? value.duration : target);
    _controller.seekTo(clamped);
    widget.onInteraction();
  }

  /// Plays or pauses; replays from the start when the video has ended.
  void _togglePlay() {
    final value = _controller.value;
    if (value.isPlaying) {
      _controller.pause();
    } else if (value.isCompleted) {
      _controller.seekTo(Duration.zero);
      _controller.play();
    } else {
      _controller.play();
    }
    widget.onInteraction();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !widget.visible,
      child: AnimatedOpacity(
        opacity: widget.visible ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x99000000), Color(0x22000000), Color(0xB3000000)],
            ),
          ),
          child: Stack(
            children: [
              _buildTopBar(context),
              _buildCenterButtons(),
              _buildBottomBar(context),
            ],
          ),
        ),
      ),
    );
  }

  /// Back arrow, plus the title in fullscreen.
  Widget _buildTopBar(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 56, 0),
          child: Row(
            children: [
              IconButton(
                tooltip: widget.fullscreen ? 'Exit fullscreen' : 'Back',
                color: Colors.white,
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: widget.onBack,
              ),
              if (widget.fullscreen)
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Rewind 10s, play/pause, forward 10s.
  Widget _buildCenterButtons() {
    return Center(
      child: ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: _controller,
        builder: (context, value, _) {
          final IconData playIcon = value.isCompleted
              ? Icons.replay_rounded
              : (value.isPlaying
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Back 10 seconds',
                iconSize: 38,
                color: Colors.white,
                icon: const Icon(Icons.replay_10_rounded),
                onPressed: () => _skip(-10),
              ),
              const SizedBox(width: 18),
              value.isBuffering && !value.isPlaying
                  ? const SizedBox(
                      width: 68,
                      height: 68,
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: CircularProgressIndicator(
                            strokeWidth: 3, color: Colors.white),
                      ),
                    )
                  : Material(
                      color: Colors.white24,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: value.isPlaying ? 'Pause' : 'Play',
                        iconSize: 40,
                        padding: const EdgeInsets.all(14),
                        color: Colors.white,
                        icon: Icon(playIcon),
                        onPressed: _togglePlay,
                      ),
                    ),
              const SizedBox(width: 18),
              IconButton(
                tooltip: 'Forward 10 seconds',
                iconSize: 38,
                color: Colors.white,
                icon: const Icon(Icons.forward_10_rounded),
                onPressed: () => _skip(10),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Seek bar, time, speed chip and fullscreen button.
  Widget _buildBottomBar(BuildContext context) {
    final theme = Theme.of(context);
    const gold = AppTheme.goldOnDark;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 8, 6),
          child: ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: _controller,
            builder: (context, value, _) {
              final totalMs = value.duration.inMilliseconds.toDouble();
              final positionMs = (_dragMs ?? value.position.inMilliseconds)
                  .toDouble()
                  .clamp(0.0, totalMs > 0 ? totalMs : 1.0);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3.5,
                      activeTrackColor: gold,
                      inactiveTrackColor: Colors.white30,
                      thumbColor: Colors.white,
                      overlayColor: Colors.white24,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 7),
                    ),
                    child: Slider(
                      min: 0,
                      max: totalMs > 0 ? totalMs : 1.0,
                      value: positionMs,
                      onChangeStart: (_) => widget.onInteraction(),
                      onChanged: (v) => setState(() => _dragMs = v),
                      onChangeEnd: (v) {
                        _controller.seekTo(Duration(milliseconds: v.round()));
                        setState(() => _dragMs = null);
                        widget.onInteraction();
                      },
                    ),
                  ),
                  Row(
                    children: [
                      const SizedBox(width: 6),
                      Text(
                        '${formatNoteTimestamp(Duration(milliseconds: positionMs.round()).inSeconds)}'
                        ' / ${formatNoteTimestamp(value.duration.inSeconds)}',
                        style: theme.textTheme.labelMedium
                            ?.copyWith(color: Colors.white),
                      ),
                      const Spacer(),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          widget.onSpeed();
                          widget.onInteraction();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white70),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            speedChipLabel(widget.speed),
                            style: theme.textTheme.labelMedium
                                ?.copyWith(color: Colors.white),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: widget.fullscreen
                            ? 'Exit fullscreen'
                            : 'Fullscreen',
                        color: Colors.white,
                        icon: Icon(widget.fullscreen
                            ? Icons.fullscreen_exit_rounded
                            : Icons.fullscreen_rounded),
                        onPressed: widget.onToggleFullscreen,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
