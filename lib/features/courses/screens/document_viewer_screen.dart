/// PDF document viewer screen for TFN (Trade For Nation).
///
/// Opens a "PDF"/"Documents" module content item's `document_url`, or a
/// certificate's `file_url` (§9.3 — "a direct link to the rendered PDF",
/// functionally identical to a document content item, so this screen is
/// reused for both rather than adding a separate `url_launcher` dependency).
/// [flutter_pdfview] renders from raw bytes, not a URL directly, so this
/// screen downloads the file itself before handing it to the viewer. Also
/// tracks whether the user has scrolled to the document's last page, to
/// gate the module's "mark complete" button/checkbox (see
/// `course_detail_provider.dart`'s `markContentConsumed`).
library;

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../streak/providers/study_provider.dart';
import '../../streak/study_session.dart';
import '../models/course_content_args.dart';
import '../providers/course_detail_provider.dart';
import '../widgets/mark_module_complete_button.dart';

/// Displays [args.title] in an app bar above a [PDFView] for [args.url]'s
/// downloaded bytes.
class DocumentViewerScreen extends ConsumerStatefulWidget {
  /// The document to display, and (if this came from a module) which
  /// module to offer marking complete.
  final CourseContentArgs args;

  /// Constructs a [DocumentViewerScreen] for the given [args].
  const DocumentViewerScreen({super.key, required this.args});

  @override
  ConsumerState<DocumentViewerScreen> createState() =>
      _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends ConsumerState<DocumentViewerScreen> {
  Uint8List? _bytes;
  String? _error;

  /// Latches once the last page has been reached, so
  /// [_markConsumedIfLastPage] only calls `markContentConsumed` once.
  bool _hasFinished = false;

  /// Counts study time (for the streak) for as long as this document is open.
  late final StudySession _studySession;

  @override
  void initState() {
    super.initState();
    _studySession = StudySession(ref.read(studyProvider.notifier))
      ..setActive(true);
    _download();
  }

  @override
  void dispose() {
    _studySession.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    setState(() => _error = null);
    try {
      final response = await http.get(Uri.parse(widget.args.url));
      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}');
      }
      if (!mounted) return;
      setState(() => _bytes = response.bodyBytes);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load this document.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final courseId = widget.args.courseId;
    final moduleId = widget.args.moduleId;

    return Scaffold(
      appBar: TfnAppBar(pageTitle: widget.args.title),
      body: Column(
        children: [
          Expanded(child: _buildViewer()),
          if (courseId != null && moduleId != null)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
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

  Widget _buildViewer() {
    if (_error != null) {
      return AppInlineMessage(
        message: _error!,
        icon: Icons.error_outline_rounded,
        onRetry: _download,
      );
    }
    final bytes = _bytes;
    if (bytes == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return PDFView(
      pdfData: bytes,
      onPageChanged: _markConsumedIfLastPage,
    );
  }

  /// Marks this content item consumed the first time the user reaches the
  /// PDF's last page (`page` is 0-based, so the last page is `total - 1`)
  /// — see `module_content_tile.dart`/`course_detail_provider.dart`.
  void _markConsumedIfLastPage(int? page, int? total) {
    if (_hasFinished || page == null || total == null) return;
    if (page < total - 1) return;
    _hasFinished = true;

    final courseId = widget.args.courseId;
    final contentId = widget.args.contentId;
    if (courseId != null && contentId != null) {
      ref
          .read(courseDetailProvider(courseId).notifier)
          .markContentConsumed(contentId);
    }
  }
}
