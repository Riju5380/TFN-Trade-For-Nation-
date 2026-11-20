/// Lesson video player screen for TFN (Trade For Nation).
///
/// Plays a lesson video — either an uploaded video streamed over HLS from
/// CloudFront (sending the signed cookies as headers) or a plain link — with
/// custom controls, and keeps the lesson tools on the same screen: notes
/// saved at the current moment, the module's lessons, and the "Mark module
/// complete" button. Fullscreen turns the phone sideways and shows only the
/// video; leaving it brings the notes back.
///
/// Also: resumes where the learner stopped, counts study time (for the
/// streak) only while playing, draws a watermark with the learner's name and
/// masked phone, and blocks screenshots/recording while open.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import '../../../core/security/screen_protection.dart';
import '../../../core/widgets/tfn_watermark.dart';
import '../../auth/providers/auth_provider.dart';
import '../../streak/models/study_data.dart';
import '../../streak/providers/study_provider.dart';
import '../../streak/study_session.dart';
import '../lesson_player_logic.dart';
import '../models/course_content_args.dart';
import '../providers/course_detail_provider.dart';
import '../widgets/lesson_video_controls.dart';
import '../widgets/lesson_video_panel.dart';

/// Shows the lesson video for [args] with its notes and lessons below.
class VideoPlayerScreen extends ConsumerStatefulWidget {
  /// The video to play, and (if this came from a module) which module to
  /// offer marking complete.
  final CourseContentArgs args;

  /// Constructs a [VideoPlayerScreen] for the given [args].
  const VideoPlayerScreen({super.key, required this.args});

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen>
    with WidgetsBindingObserver {
  late final VideoPlayerController _controller;

  /// Counts study time (for the streak) only while the video is playing.
  late final StudySession _studySession;

  /// Kept so `dispose` can save the final position without touching `ref`.
  late final StudyNotifier _study;

  /// The video's position in whole seconds, for the note box and notes.
  final ValueNotifier<int> _positionSeconds = ValueNotifier<int>(0);

  Timer? _hideTimer;
  Timer? _saveTimer;

  bool _ready = false;
  bool _failed = false;
  bool _controlsVisible = true;
  bool _fullscreen = false;
  double _speed = 1.0;

  /// Latches once the video has genuinely reached its end, so
  /// [markContentConsumed] fires exactly once — [VideoPlayerValue.isCompleted]
  /// itself flips back to `false` the moment the user seeks away from the
  /// end, so it can't be read live at gate-check time.
  bool _hasFinished = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ScreenProtection.setSecure(true);
    _study = ref.read(studyProvider.notifier);
    _studySession = StudySession(_study);

    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.args.url),
      // The CloudFront cookies for an uploaded video; empty for plain links.
      httpHeaders: widget.args.headers,
    )..addListener(_onVideoChanged);

    _controller.initialize().then((_) async {
      if (!mounted) return;
      await _resumeIfSaved();
      if (!mounted) return;
      setState(() => _ready = true);
      await _controller.play();
      _scheduleHide();
    }).catchError((Object _) {
      // Without this the screen would show a spinner forever.
      if (mounted) setState(() => _failed = true);
    });

    // Save where the learner is every few seconds, so a crash or a quick
    // exit still resumes close to the right place.
    _saveTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _savePosition());
  }

  /// Seeks to the saved position, unless the lesson was left near its end
  /// (then it starts over rather than resuming on the last seconds).
  Future<void> _resumeIfSaved() async {
    final contentId = widget.args.contentId;
    if (contentId == null) return;
    final saved = _study.positionFor(StudyData.videoKey(contentId));
    final total = _controller.value.duration.inSeconds;
    if (saved > 0 && saved < total - 3) {
      await _controller.seekTo(Duration(seconds: saved));
      _positionSeconds.value = saved;
    }
  }

  /// Stores the current position (or clears it once the video is finished).
  void _savePosition() {
    final contentId = widget.args.contentId;
    if (contentId == null || !_ready) return;
    final value = _controller.value;
    final nearEnd =
        value.position >= value.duration - const Duration(seconds: 3);
    _study.savePosition(
      StudyData.videoKey(contentId),
      nearEnd ? 0 : value.position.inSeconds,
    );
  }

  /// Runs on every player change: updates the position, tells the study
  /// session whether the video is playing, keeps the controls visible while
  /// paused, and checks for completion.
  void _onVideoChanged() {
    final value = _controller.value;
    _positionSeconds.value = value.position.inSeconds;
    _studySession.setActive(value.isPlaying);
    if (!value.isPlaying && !_controlsVisible && mounted) {
      setState(() => _controlsVisible = true);
    }
    _checkForCompletion();
  }

  /// Marks this content item consumed the first time playback reaches the
  /// end — see `module_content_tile.dart`/`course_detail_provider.dart`.
  void _checkForCompletion() {
    if (_hasFinished || !_controller.value.isCompleted) return;
    _hasFinished = true;

    final courseId = widget.args.courseId;
    final contentId = widget.args.contentId;
    if (courseId != null && contentId != null) {
      ref
          .read(courseDetailProvider(courseId).notifier)
          .markContentConsumed(contentId);
    }
  }

  /// Hides the controls after a few seconds of playback.
  void _scheduleHide() {
    _hideTimer?.cancel();
    if (!_controller.value.isPlaying) return;
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _controller.value.isPlaying) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  /// Shows or hides the controls when the video is tapped.
  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  /// Jumps the video to [seconds] (used when a saved note is tapped).
  void _seekTo(int seconds) {
    _controller.seekTo(Duration(seconds: seconds));
    _controller.play();
    setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  /// Turns the phone sideways and hides the notes, leaving only the video.
  Future<void> _enterFullscreen() async {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    if (mounted) setState(() => _fullscreen = true);
  }

  /// Returns to portrait with the notes and system bars back.
  Future<void> _exitFullscreen() async {
    await SystemChrome.setPreferredOrientations(const []);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    if (mounted) setState(() => _fullscreen = false);
  }

  /// Opens the speed picker sheet and applies the chosen speed.
  Future<void> _showSpeedSheet() async {
    final chosen = await showModalBottomSheet<double>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => _SpeedSheet(current: _speed),
    );
    if (chosen == null) return;
    await _controller.setPlaybackSpeed(chosen);
    if (mounted) setState(() => _speed = chosen);
  }

  /// Pauses the video when the app goes to the background (home button,
  /// switching apps, screen off) so it never keeps playing out of sight. It
  /// stays paused when the learner comes back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _ready) {
      _controller.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hideTimer?.cancel();
    _saveTimer?.cancel();

    // Stop and release the player FIRST. Everything after this point must
    // never be able to stop it from happening, so state writes (position,
    // study time) are deferred until after teardown — see the note on
    // `StudySession.dispose`.
    final contentId = widget.args.contentId;
    final value = _controller.value;
    final nearEnd =
        _ready && value.position >= value.duration - const Duration(seconds: 3);
    final seconds = value.position.inSeconds;
    _controller.removeListener(_onVideoChanged);
    _controller.dispose();

    _studySession.dispose();
    _positionSeconds.dispose();
    ScreenProtection.setSecure(false);
    if (_fullscreen) {
      SystemChrome.setPreferredOrientations(const []);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }

    if (contentId != null && _ready) {
      final study = _study;
      scheduleMicrotask(() => study.savePosition(
            StudyData.videoKey(contentId),
            nearEnd ? 0 : seconds,
          ));
    }
    super.dispose();
  }

  /// The video itself with the watermark and controls on top.
  Widget _buildPlayer() {
    final user = ref.watch(authProvider).user;
    final watermark = watermarkLabel(user?.name, user?.phoneNumber);

    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_failed)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'This video could not be played. Please check your '
                  'connection and try opening it again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          else if (!_ready)
            const Center(child: CircularProgressIndicator(color: Colors.white))
          else
            Center(
              child: AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              ),
            ),
          if (_ready)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _toggleControls,
              ),
            ),
          if (_ready)
            Positioned(
              top: 10,
              right: 14,
              child: SafeArea(child: TfnWatermark(text: watermark)),
            ),
          if (_ready)
            Positioned.fill(
              child: LessonVideoControls(
                controller: _controller,
                visible: _controlsVisible,
                fullscreen: _fullscreen,
                title: widget.args.title,
                speed: _speed,
                onBack: _fullscreen ? _exitFullscreen : () => context.pop(),
                onToggleFullscreen:
                    _fullscreen ? _exitFullscreen : _enterFullscreen,
                onSpeed: _showSpeedSheet,
                onInteraction: _scheduleHide,
              ),
            ),
          // Back arrow while loading or failed, when the controls aren't
          // there yet.
          if (!_ready)
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  tooltip: 'Back',
                  color: Colors.white,
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => context.pop(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = _buildPlayer();

    if (_fullscreen) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _exitFullscreen();
        },
        child: Scaffold(backgroundColor: Colors.black, body: player),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Light status-bar icons over the black video area.
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: Column(
          children: [
            ColoredBox(
              color: Colors.black,
              child: SafeArea(
                bottom: false,
                child: AspectRatio(aspectRatio: 16 / 9, child: player),
              ),
            ),
            Expanded(
              child: LessonVideoPanel(
                args: widget.args,
                positionSeconds: _positionSeconds,
                onSeek: _seekTo,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The "Playback speed" bottom sheet: pick 0.5x to 2.0x; the current speed
/// has a check mark. Pops with the chosen speed.
class _SpeedSheet extends StatelessWidget {
  final double current;

  const _SpeedSheet({required this.current});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Scrollable, so every speed stays reachable on a short (landscape)
    // screen instead of the lower options being cut off.
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Playback speed', style: theme.textTheme.titleMedium),
            ),
            for (final speed in kPlaybackSpeeds)
              ListTile(
                title: Text(speedMenuLabel(speed)),
                trailing: speed == current
                    ? Icon(Icons.check_rounded,
                        color: theme.colorScheme.primary)
                    : null,
                onTap: () => Navigator.of(context).pop(speed),
              ),
          ],
        ),
      ),
    );
  }
}
