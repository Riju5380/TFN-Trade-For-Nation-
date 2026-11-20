/// Video player screen for TFN (Trade For Nation).
///
/// Plays a "Video"/"Links" module content item's `external_url` — always a
/// link to cloud-hosted media (never an uploaded file — §9.1), served here
/// as an HLS stream via CloudFront/MediaConvert. [video_player] handles HLS
/// natively on both iOS (AVPlayer) and Android (ExoPlayer); [chewie] adds
/// the on-screen controls/fullscreen chrome on top of it.
library;

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../streak/providers/study_provider.dart';
import '../../streak/study_session.dart';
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

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  late final VideoPlayerController _videoController;
  ChewieController? _chewieController;

  /// Latches once the video has genuinely reached its end, so
  /// [markContentConsumed] fires exactly once — [VideoPlayerValue.isCompleted]
  /// itself flips back to `false` the moment the user seeks away from the
  /// end, so it can't be read live at gate-check time.
  bool _hasFinished = false;

  /// Counts study time (for the streak) only while the video is playing.
  late final StudySession _studySession;

  @override
  void initState() {
    super.initState();
    _studySession = StudySession(ref.read(studyProvider.notifier));
    _videoController = VideoPlayerController.networkUrl(
      Uri.parse(widget.args.url),
      // The CloudFront cookies for an uploaded video; empty for plain links.
      httpHeaders: widget.args.headers,
    );
    _videoController.addListener(_onVideoValueChanged);
    _videoController.initialize().then((_) {
      if (!mounted) return;
      setState(() {
        _chewieController = ChewieController(
          videoPlayerController: _videoController,
          autoPlay: true,
          aspectRatio: _videoController.value.aspectRatio,
        );
      });
    }).catchError((Object _) {
      // Without this the screen would show a spinner forever.
      if (mounted) setState(() => _failed = true);
    });
  }

  /// Set when the player could not start (bad link, expired access, no
  /// network); shows a message instead of an endless spinner.
  bool _failed = false;

  /// Runs on every player change: tells the study session whether the video
  /// is playing right now, then checks for completion.
  void _onVideoValueChanged() {
    _studySession.setActive(_videoController.value.isPlaying);
    _checkForCompletion();
  }

  /// Marks this content item consumed the first time playback reaches the
  /// end — see `module_content_tile.dart`/`course_detail_provider.dart`.
  void _checkForCompletion() {
    if (_hasFinished || !_videoController.value.isCompleted) return;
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
    _studySession.dispose();
    _videoController.removeListener(_onVideoValueChanged);
    _chewieController?.dispose();
    _videoController.dispose();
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
              child: _failed
                  ? const AppInlineMessage(
                      message: 'This video could not be played. Please check '
                          'your connection and try opening it again.',
                      icon: Icons.error_outline_rounded,
                    )
                  : _chewieController == null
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
