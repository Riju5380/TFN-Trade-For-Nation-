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
import '../../../core/widgets/tfn_app_bar.dart';
import '../models/course_content_args.dart';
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

  @override
  void initState() {
    super.initState();
    _videoController =
        VideoPlayerController.networkUrl(Uri.parse(widget.args.url));
    _videoController.initialize().then((_) {
      if (!mounted) return;
      setState(() {
        _chewieController = ChewieController(
          videoPlayerController: _videoController,
          autoPlay: true,
          aspectRatio: _videoController.value.aspectRatio,
        );
      });
    });
  }

  @override
  void dispose() {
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
                // (§9.1) — no fragile end-of-playback detection needed, so
                // this is always tappable until actually marked complete,
                // rather than gated on reaching the end of the video.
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
