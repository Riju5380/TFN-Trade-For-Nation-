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
/// `better_player` package isn't needed; [chewie] adds the on-screen
/// controls/fullscreen chrome on top of it.
library;

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../models/course_content_args.dart';
import '../providers/course_detail_provider.dart';
import '../widgets/mark_module_complete_button.dart';

/// Displays [args.title] in an app bar above a [Chewie] player for [args.url].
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
  ChewieController? _chewieController;

  /// When the current cookies expire — starts as [CourseContentArgs.expiresAt]
  /// and moves forward each time fresh cookies are fetched.
  DateTime? _expiresAt;

  /// Latches once the video has genuinely reached its end, so
  /// [markContentConsumed] fires exactly once — [VideoPlayerValue.isCompleted]
  /// itself flips back to `false` the moment the user seeks away from the
  /// end, so it can't be read live at gate-check time.
  bool _hasFinished = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _expiresAt = widget.args.expiresAt;
    _startPlayback(widget.args.url, widget.args.httpHeaders);
  }

  /// Builds a player for [url], sending [headers] (the CloudFront `Cookie`
  /// header) with the playlist and every video segment request. Starts at
  /// [startAt] — used to resume where the user was after a cookie refresh.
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
    controller.addListener(_checkForCompletion);
    controller.initialize().then((_) async {
      if (!mounted || _videoController != controller) return;
      if (startAt > Duration.zero) await controller.seekTo(startAt);
      if (!mounted || _videoController != controller) return;
      setState(() {
        _chewieController = ChewieController(
          videoPlayerController: controller,
          autoPlay: true,
          aspectRatio: controller.value.aspectRatio,
        );
      });
    });
  }

  /// When the app comes back from the background, checks whether the
  /// CloudFront cookies expired meanwhile. If so, the next segment request
  /// would fail with `403` and look like a corrupted stream, so this
  /// re-fetches the course for fresh cookies first (§5.14a "Expiry handling").
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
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

    _disposePlayers();
    setState(() => _expiresAt = fresh.expiresAt);
    _startPlayback(fresh.hlsUrl!, fresh.httpHeaders, startAt: position);
  }

  /// Releases the current player controllers (before a rebuild, or on
  /// leaving the screen).
  void _disposePlayers() {
    _videoController?.removeListener(_checkForCompletion);
    _chewieController?.dispose();
    _videoController?.dispose();
    _chewieController = null;
    _videoController = null;
  }

  /// Marks this content item consumed the first time playback reaches the
  /// end — see `module_content_tile.dart`/`course_detail_provider.dart`.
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
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposePlayers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courseId = widget.args.courseId;
    final moduleId = widget.args.moduleId;

    return Scaffold(
      appBar: TfnAppBar(pageTitle: widget.args.title),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _chewieController == null
                  ? const CircularProgressIndicator()
                  : Chewie(controller: _chewieController!),
            ),
          ),
          if (courseId != null && moduleId != null)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                // The backend trusts the app's own definition of "finished"
                // (§9.1) — the button itself (see mark_module_complete_button.dart)
                // stays disabled until this video (and every other openable
                // item in the module) is actually consumed, per
                // _checkForCompletion above.
                child: MarkModuleCompleteButton(
                  courseId: courseId,
                  moduleId: moduleId,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
