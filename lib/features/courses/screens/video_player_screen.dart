/// Video player screen for TFN (Trade For Nation).
///
/// Plays a module content item's video. Since 12 Oct 2026 (§5.14a) a
/// "Video" item is an uploaded file streamed as HLS from a private
/// CloudFront distribution: every request must carry three signed cookies,
/// which [CourseContentArgs.httpHeaders] holds as one `Cookie` header. A
/// "Links" item is still a plain `external_url` with no headers.
///
/// [video_player] handles HLS natively on both iOS (AVPlayer) and Android
/// (ExoPlayer) and accepts custom `httpHeaders`, so the backend's suggested
/// `better_player` package isn't needed. The controls are TFN's own
/// ([LessonVideoOverlay]) on top of it, so the player can offer playback
/// speed, 10-second skips, fullscreen, timestamped notes, a lesson list,
/// resume-where-you-left-off, autoplay of the next lesson and screen-capture
/// protection.
///
/// Not offered: a manual quality picker (HLS adapts quality automatically and
/// `video_player` does not expose the renditions) and picture-in-picture
/// (needs native code that is not built yet).
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../core/security/secure_screen.dart';
import '../../../core/storage/study_storage.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_content_args.dart';
import '../models/course_model.dart';
import '../models/lesson_note_model.dart';
import '../models/lesson_ref_model.dart';
import '../models/study_activity_model.dart';
import '../providers/course_detail_provider.dart';
import '../providers/lesson_study_provider.dart';
import '../providers/my_notes_provider.dart';
import '../providers/study_activity_provider.dart';
import '../widgets/lesson_study_panels.dart';
import '../widgets/lesson_video_overlay.dart';
import '../widgets/mark_module_complete_button.dart';
import '../widgets/premium_badge.dart';

/// Playback speeds offered in the speed sheet.
const List<double> _kSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

/// How long the controls stay visible after the last interaction.
const Duration _kControlsHideDelay = Duration(seconds: 3);

/// Seconds shown on the "Up next" countdown before the next lesson starts.
const int _kAutoNextSeconds = 5;

/// Displays the lesson video for [args] with TFN's own controls, plus the
/// notes and lessons tabs underneath.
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
  VideoPlayerController? _videoController;

  /// Whether [_videoController] has finished initializing and is showing.
  bool _ready = false;

  /// When the current cookies expire — starts as [CourseContentArgs.expiresAt]
  /// and moves forward each time fresh cookies are fetched.
  DateTime? _expiresAt;

  /// Latches once the video has genuinely reached its end, so
  /// [markContentConsumed] fires exactly once — [VideoPlayerValue.isCompleted]
  /// itself flips back to `false` the moment the user seeks away from the
  /// end, so it can't be read live at gate-check time.
  bool _hasFinished = false;

  bool _isFullscreen = false;
  bool _controlsVisible = true;
  double _speed = 1.0;

  /// 0 = Notes tab, 1 = Lessons tab.
  int _tab = 0;

  /// Study storage, read once in [initState]. Kept as a field because using
  /// `ref` while the screen is being torn down throws, which used to abort
  /// [dispose] before the player was released (video kept playing after Back).
  late final StudyStorage _storage;

  /// Study-activity notifier, cached for the same reason as [_storage].
  late final StudyActivityNotifier _activity;

  Timer? _hideTimer;
  Timer? _resumeTimer;
  Timer? _autoNextTimer;

  /// The lesson queued to play next after this one ends (null = none).
  LessonEntry? _autoNext;
  int _autoNextCountdown = _kAutoNextSeconds;

  /// The content id used to key notes/resume data. Plain links have none.
  int? get _contentId => widget.args.contentId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SecureScreen.enable();
    _storage = ref.read(studyStorageProvider);
    _activity = ref.read(studyActivityProvider.notifier);
    _expiresAt = widget.args.expiresAt;
    _begin();
  }

  /// Looks up where the student stopped last time, then starts playback
  /// there.
  Future<void> _begin() async {
    final contentId = _contentId;
    Duration startAt = Duration.zero;
    if (contentId != null) {
      startAt = await readResumePoint(_storage, contentId) ?? Duration.zero;
    }
    // A jump from My Notes overrides the saved resume point.
    startAt = widget.args.startAt ?? startAt;
    if (!mounted) return;
    _startPlayback(widget.args.url, widget.args.httpHeaders, startAt: startAt);
  }

  /// Builds a player for [url], sending [headers] (the CloudFront `Cookie`
  /// header) with the playlist and every video segment request. Starts at
  /// [startAt] — used to resume where the user was, including after a
  /// cookie refresh.
  void _startPlayback(
    String url,
    Map<String, String> headers, {
    Duration startAt = Duration.zero,
  }) {
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      httpHeaders: headers,
    );
    _videoController = controller;
    controller.addListener(_onVideoTick);
    controller.initialize().then((_) async {
      if (!mounted || _videoController != controller) return;
      if (startAt > Duration.zero) await controller.seekTo(startAt);
      await controller.setPlaybackSpeed(_speed);
      if (!mounted || _videoController != controller) return;
      await controller.play();
      // The user may have left while play() was starting.
      if (!mounted || _videoController != controller) return;
      setState(() => _ready = true);
      _scheduleHide();
      _resumeTimer?.cancel();
      _resumeTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        _saveResume();
        _countStudyTime();
      });
      _rememberLastLesson();
    });
  }

  /// Runs on every player update: keeps the screen awake while playing and
  /// checks for the end of the video.
  void _onVideoTick() {
    final controller = _videoController;
    if (controller == null) return;
    if (controller.value.isPlaying) {
      WakelockPlus.enable();
    } else {
      WakelockPlus.disable();
    }
    _checkForCompletion();
  }

  /// Adds the 5 seconds since the last tick to today's study time, but only
  /// while the video is actually playing.
  void _countStudyTime() {
    final playing = _videoController?.value.isPlaying ?? false;
    if (playing) _activity.addSeconds(5);
  }

  /// Records this lesson as the one to "Continue learning" from on Home.
  void _rememberLastLesson() {
    final courseId = widget.args.courseId;
    final moduleId = widget.args.moduleId;
    final contentId = widget.args.contentId;
    if (courseId == null || moduleId == null || contentId == null) return;
    final courseTitle =
        ref.read(courseDetailProvider(courseId)).course?.title ?? '';
    _activity.setLastLesson(LastLesson(
      courseId: courseId,
      moduleId: moduleId,
      contentId: contentId,
      courseTitle: courseTitle,
      lessonTitle: widget.args.title,
    ));
  }

  /// Records which lesson (and course) the student is taking notes in, so
  /// My Notes can group and reopen them. Safe to call for every note.
  Future<void> _rememberLessonForNotes() async {
    final courseId = widget.args.courseId;
    final moduleId = widget.args.moduleId;
    final contentId = widget.args.contentId;
    if (courseId == null || moduleId == null || contentId == null) return;
    final courseTitle =
        ref.read(courseDetailProvider(courseId)).course?.title ?? '';
    await rememberLessonRef(
      _storage,
      LessonRef(
        contentId: contentId,
        courseId: courseId,
        moduleId: moduleId,
        courseTitle: courseTitle,
        lessonTitle: widget.args.title,
      ),
    );
  }

  /// Saves the current position so the lesson resumes there next time.
  void _saveResume() {
    final contentId = _contentId;
    final controller = _videoController;
    if (contentId == null || controller == null || _hasFinished) return;
    if (!controller.value.isInitialized) return;
    writeResumePoint(_storage, contentId, controller.value.position);
  }

  /// When the app comes back from the background, checks whether the
  /// CloudFront cookies expired meanwhile. If so, the next segment request
  /// would fail with `403` and look like a corrupted stream, so this
  /// re-fetches the course for fresh cookies first (§5.14a "Expiry handling").
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.paused) {
      // No picture-in-picture yet, so stop the lesson when the app is
      // backgrounded instead of letting it play on with the screen off.
      _videoController?.pause();
      _saveResume();
      _activity.flush();
    }
    if (lifecycleState != AppLifecycleState.resumed) return;
    final expiresAt = _expiresAt;
    if (expiresAt == null || DateTime.now().isBefore(expiresAt)) return;
    _refreshCookiesAndResume();
  }

  /// Re-fetches the course, picks up this video's fresh cookies, and
  /// rebuilds the player at the same position. Does nothing for a plain
  /// link (no course/content id) or if the video is no longer playable.
  Future<void> _refreshCookiesAndResume() async {
    final courseId = widget.args.courseId;
    final contentId = widget.args.contentId;
    if (courseId == null || contentId == null) return;

    final position = _videoController?.value.position ?? Duration.zero;
    await ref.read(courseDetailProvider(courseId).notifier).refresh();
    final fresh = ref
        .read(courseDetailProvider(courseId))
        .course
        ?.findContent(contentId)
        ?.video;
    if (!mounted || fresh == null || !fresh.isPlayable) return;

    _disposePlayer();
    setState(() {
      _ready = false;
      _expiresAt = fresh.expiresAt;
    });
    _startPlayback(fresh.hlsUrl!, fresh.httpHeaders, startAt: position);
  }

  /// Releases the current player controller (before a rebuild, or on
  /// leaving the screen).
  void _disposePlayer() {
    _resumeTimer?.cancel();
    _videoController?.removeListener(_onVideoTick);
    _videoController?.pause();
    _videoController?.dispose();
    _videoController = null;
  }

  /// Marks this content item consumed the first time playback reaches the
  /// end — see `module_content_tile.dart`/`course_detail_provider.dart` —
  /// then clears the resume point and offers the next lesson.
  void _checkForCompletion() {
    final controller = _videoController;
    if (_hasFinished || controller == null || !controller.value.isCompleted) {
      return;
    }
    _hasFinished = true;

    final courseId = widget.args.courseId;
    final contentId = widget.args.contentId;
    if (courseId != null && contentId != null) {
      ref
          .read(courseDetailProvider(courseId).notifier)
          .markContentConsumed(contentId);
      // Finished: next time this lesson starts from the top.
      writeResumePoint(_storage, contentId, null);
    }
    _startAutoNext();
  }

  // ---------------------------------------------------------------------
  // Lessons / autoplay
  // ---------------------------------------------------------------------

  /// Every ready, unlocked video lesson in this course, in course order.
  List<LessonEntry> get _lessons {
    final courseId = widget.args.courseId;
    if (courseId == null) return const [];
    final course = ref.watch(courseDetailProvider(courseId)).course;
    if (course == null) return const [];
    return [
      for (final module in course.modules)
        for (final content in module.contents)
          if (content.payloadKind == ContentPayloadKind.video)
            LessonEntry(module: module, content: content),
    ];
  }

  /// The lesson after this one, or `null` if this is the last.
  LessonEntry? _nextLesson() {
    final lessons = _lessons;
    final index = lessons.indexWhere((l) => l.content.id == _contentId);
    if (index < 0 || index + 1 >= lessons.length) return null;
    return lessons[index + 1];
  }

  /// Starts the "Up next" countdown if there is a next lesson.
  void _startAutoNext() {
    final next = _nextLesson();
    if (next == null || !mounted) return;
    setState(() {
      _autoNext = next;
      _autoNextCountdown = _kAutoNextSeconds;
    });
    _autoNextTimer?.cancel();
    _autoNextTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_autoNextCountdown <= 1) {
        timer.cancel();
        final entry = _autoNext;
        if (entry != null) _openLesson(entry);
      } else {
        setState(() => _autoNextCountdown--);
      }
    });
  }

  /// Cancels the "Up next" countdown.
  void _cancelAutoNext() {
    _autoNextTimer?.cancel();
    setState(() => _autoNext = null);
  }

  /// Opens [entry] in place of this lesson.
  ///
  /// The CloudFront cookies expire (~3 hours after the course was fetched).
  /// If they already have, re-fetch the course first and use the fresh
  /// cookies — an expired cookie makes every video request fail with `403`.
  Future<void> _openLesson(LessonEntry entry) async {
    final courseId = widget.args.courseId;
    if (courseId == null) return;
    _autoNextTimer?.cancel();
    _saveResume();

    var video = entry.content.video!;
    if (video.isExpired) {
      await ref.read(courseDetailProvider(courseId).notifier).refresh();
      final fresh = ref
          .read(courseDetailProvider(courseId))
          .course
          ?.findContent(entry.content.id)
          ?.video;
      if (fresh == null || !fresh.isPlayable) return;
      video = fresh;
    }
    if (!mounted) return;
    context.pushReplacement(
      '/course-content/video',
      extra: CourseContentArgs(
        url: video.hlsUrl!,
        httpHeaders: video.httpHeaders,
        expiresAt: video.expiresAt,
        title: entry.content.title,
        courseId: courseId,
        moduleId: entry.module.id,
        contentId: entry.content.id,
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Controls
  // ---------------------------------------------------------------------

  /// Hides the controls after [_kControlsHideDelay] while the video plays.
  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_kControlsHideDelay, () {
      final playing = _videoController?.value.isPlaying ?? false;
      if (mounted && playing) setState(() => _controlsVisible = false);
    });
  }

  /// Shows the controls and restarts the auto-hide timer.
  void _showControls() {
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    _scheduleHide();
  }

  /// Taps on the video: hide the controls if shown, show them if hidden.
  void _toggleControls() {
    if (_controlsVisible) {
      _hideTimer?.cancel();
      setState(() => _controlsVisible = false);
    } else {
      _showControls();
    }
  }

  /// Enters or leaves fullscreen (landscape, system bars hidden).
  Future<void> _toggleFullscreen() async {
    final enter = !_isFullscreen;
    setState(() => _isFullscreen = enter);
    if (enter) {
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await _restoreSystemChrome();
    }
    _showControls();
  }

  /// Puts orientation and system bars back to normal (portrait, visible).
  Future<void> _restoreSystemChrome() async {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  /// Opens the playback-speed sheet and applies the chosen speed.
  Future<void> _pickSpeed() async {
    _hideTimer?.cancel();
    final picked = await showModalBottomSheet<double>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Playback speed',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ),
            for (final speed in _kSpeeds)
              ListTile(
                title: Text(speed == 1.0 ? 'Normal' : '${speed}x'),
                trailing: speed == _speed
                    ? Icon(Icons.check_rounded,
                        color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () => Navigator.pop(context, speed),
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      await _videoController?.setPlaybackSpeed(picked);
      setState(() => _speed = picked);
    }
    _showControls();
  }

  /// Handles the back arrow: leaves fullscreen first, otherwise the screen.
  void _onBack() {
    if (_isFullscreen) {
      _toggleFullscreen();
    } else {
      context.pop();
    }
  }

  /// Jumps the video to [position] (tapping a note).
  void _seekTo(Duration position) {
    _videoController?.seekTo(position);
    _showControls();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hideTimer?.cancel();
    _autoNextTimer?.cancel();
    // Save the position, then ALWAYS release the player, even if saving
    // fails — a leaked player keeps playing audio after the screen is gone.
    try {
      _saveResume();
      _activity.flush();
    } finally {
      _disposePlayer();
    }
    WakelockPlus.disable();
    SecureScreen.disable();
    // Always leave the screen in normal portrait, even if the user left
    // while in fullscreen.
    _restoreSystemChrome();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------

  /// Whether this lesson's course is a premium course (priced above
  /// `Course.premiumPriceThreshold`), which gets gold accents.
  bool get _isPremiumCourse {
    final courseId = widget.args.courseId;
    if (courseId == null) return false;
    return ref.watch(courseDetailProvider(courseId)).course?.isPremium ?? false;
  }

  /// A faint "who is watching" label drawn over the video, to deter
  /// re-sharing recordings. Shows the logged-in user's name and the tail of
  /// their phone number.
  String? _watermarkText() {
    final user = ref.watch(authProvider).user;
    if (user == null) return null;
    final phone = user.phoneNumber;
    final tail = phone.length > 3 ? phone.substring(phone.length - 3) : phone;
    return '${user.name} · ••••$tail';
  }

  /// The video with its overlay controls, watermark and "Up next" card.
  Widget _buildPlayer() {
    final controller = _videoController;
    final theme = Theme.of(context);
    final contentId = _contentId;
    final notes = contentId == null
        ? const <LessonNote>[]
        : ref.watch(lessonNotesProvider(contentId));
    final watermark = _watermarkText();

    final stack = Stack(
      fit: StackFit.expand,
      children: [
        if (_ready && controller != null)
          Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            ),
          )
        else
          const Center(child: CircularProgressIndicator(color: Colors.white)),

        // Taps on the bare video show/hide the controls.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleControls,
          ),
        ),

        if (_ready && controller != null)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !_controlsVisible,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: GestureDetector(
                  onTap: _toggleControls,
                  child: LessonVideoOverlay(
                    controller: controller,
                    notes: notes,
                    speed: _speed,
                    isFullscreen: _isFullscreen,
                    title: widget.args.title,
                    onBack: _onBack,
                    onToggleFullscreen: _toggleFullscreen,
                    onSpeedTap: _pickSpeed,
                    onInteraction: _showControls,
                    accentColor:
                        _isPremiumCourse ? theme.colorScheme.tertiary : null,
                  ),
                ),
              ),
            ),
          )
        else
          // Before the video is ready there is still a way out.
          Positioned(
            left: 4,
            top: 4,
            child: SafeArea(
              child: IconButton(
                tooltip: 'Back',
                color: Colors.white,
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _onBack,
              ),
            ),
          ),

        if (watermark != null)
          Positioned(
            right: 16,
            top: 16,
            child: IgnorePointer(
              child: Text(
                watermark,
                style: const TextStyle(
                  color: Color(0x59FFFFFF),
                  fontSize: 11,
                  fontFamily: 'JetBrainsMono',
                ),
              ),
            ),
          ),

        if (_autoNext != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 52,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xE6000000),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Up next: ${_autoNext!.content.title} '
                      '· $_autoNextCountdown',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  TextButton(
                    onPressed: _cancelAutoNext,
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => _openLesson(_autoNext!),
                    child: const Text('Play now'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );

    return ColoredBox(
      key: const ValueKey('lesson-player'),
      color: Colors.black,
      child: _isFullscreen
          ? stack
          : AspectRatio(aspectRatio: 16 / 9, child: stack),
    );
  }

  /// Notes / Lessons tab selector.
  Widget _buildTabs() {
    return Padding(
      key: const ValueKey('lesson-tabs'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('Notes'),
            showCheckmark: false,
            selected: _tab == 0,
            onSelected: (_) => setState(() => _tab = 0),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Lessons'),
            showCheckmark: false,
            selected: _tab == 1,
            onSelected: (_) => setState(() => _tab = 1),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final courseId = widget.args.courseId;
    final moduleId = widget.args.moduleId;
    final contentId = _contentId;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return PopScope(
      canPop: !_isFullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isFullscreen) _toggleFullscreen();
      },
      child: Scaffold(
        backgroundColor: _isFullscreen ? Colors.black : null,
        body: _isFullscreen
            ? _buildPlayer()
            : SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _buildPlayer(),
                    // Every section has a Key on purpose: when the keyboard
                    // opens, the title and the Mark complete button are
                    // removed from this Column. Without keys, Flutter
                    // would match the remaining children by position, rebuild
                    // the note field from scratch and drop its focus, which
                    // closes the keyboard the moment it opens.
                    if (!keyboardOpen)
                      Padding(
                        key: const ValueKey('lesson-title'),
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_isPremiumCourse) ...[
                                const PremiumBadge(),
                                const SizedBox(height: 8),
                              ],
                              Text(widget.args.title,
                                  style: theme.textTheme.headlineSmall),
                            ],
                          ),
                        ),
                      ),
                    if (contentId != null) ...[
                      _buildTabs(),
                      Expanded(
                        key: const ValueKey('lesson-panel'),
                        child: _tab == 0
                            ? LessonNotesPanel(
                                notes:
                                    ref.watch(lessonNotesProvider(contentId)),
                                onSeek: _seekTo,
                                onDelete: (id) => ref
                                    .read(
                                        lessonNotesProvider(contentId).notifier)
                                    .remove(id),
                              )
                            : LessonListPanel(
                                lessons: _lessons,
                                currentContentId: contentId,
                                onOpen: _openLesson,
                              ),
                      ),
                      if (_tab == 0 && _videoController != null)
                        LessonAddNoteBar(
                          key: const ValueKey('lesson-add-note'),
                          video: _videoController!,
                          onSave: (position, text) async {
                            await _rememberLessonForNotes();
                            await ref
                                .read(lessonNotesProvider(contentId).notifier)
                                .add(position, text);
                          },
                        ),
                    ] else
                      const Spacer(key: ValueKey('lesson-spacer')),
                    if (courseId != null && moduleId != null && !keyboardOpen)
                      SafeArea(
                        key: const ValueKey('lesson-mark-complete'),
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                          // The backend trusts the app's own definition of
                          // "finished" (§9.1) — the button itself (see
                          // mark_module_complete_button.dart) stays disabled
                          // until this video (and every other openable item
                          // in the module) is actually consumed, per
                          // _checkForCompletion above.
                          child: MarkModuleCompleteButton(
                            courseId: courseId,
                            moduleId: moduleId,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
