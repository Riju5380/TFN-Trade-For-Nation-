/// Certifications screen — reachable from Home's "Certifications" quick action.
///
/// Per REQUIREMENTS.md §6, a course's certificate only becomes available
/// once the admin has reviewed it. `GET /certificates` (§5.11) never returns
/// a still-pending certificate, but does return both approved (real,
/// downloadable) and rejected (with a reason, no file) ones — there's no
/// separate pending state to filter out, just these two outcomes to render
/// differently.
library;

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../models/course_content_args.dart';
import '../models/course_model.dart';
import '../providers/certificates_provider.dart';

/// Displays every one of the current user's admin-approved certificates.
class CertificationsScreen extends ConsumerWidget {
  /// Constructs a [CertificationsScreen].
  const CertificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(certificatesProvider);

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Certifications'),
      body: _buildBody(context, ref, state),
    );
  }

  Widget _buildBody(
      BuildContext context, WidgetRef ref, CertificatesState state) {
    if (state.isLoading && state.certificates.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.certificates.isEmpty) {
      return AppInlineMessage(
        message: state.error!,
        icon: Icons.error_outline_rounded,
        onRetry: () => ref.read(certificatesProvider.notifier).fetch(),
      );
    }

    if (state.certificates.isEmpty) {
      // Still wrapped in RefreshIndicator (via a scrollable empty state) —
      // there's no push notification for certificate approval, so pulling
      // to refresh from an empty list is a real, expected user action, not
      // just something to offer once a first certificate exists.
      return RefreshIndicator(
        onRefresh: () => ref.read(certificatesProvider.notifier).refresh(),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: const TfnEmptyState(
                icon: Icons.workspace_premium_outlined,
                title: 'No certificates yet',
                message: 'Complete a purchased course, pass its exam, and wait '
                    'for admin approval to see your certificate here.',
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(certificatesProvider.notifier).refresh(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        itemCount: state.certificates.length,
        separatorBuilder: (context, index) => const SizedBox(height: 14),
        itemBuilder: (context, index) =>
            _CertificateTile(certificate: state.certificates[index]),
      ),
    );
  }
}

/// One certificate row — approved renders as a tappable, downloadable
/// entry (with its own download-to-device button); rejected renders its
/// [Certificate.rejectionReason] instead and isn't tappable (there's no
/// file to open).
class _CertificateTile extends StatefulWidget {
  final Certificate certificate;

  const _CertificateTile({required this.certificate});

  @override
  State<_CertificateTile> createState() => _CertificateTileState();
}

class _CertificateTileState extends State<_CertificateTile> {
  bool _isDownloading = false;

  /// Downloads this certificate's PDF, then opens the system "Save As"
  /// picker (via [FileSaver.saveAs]) so the user picks where it goes (e.g.
  /// Downloads) — unlike writing straight to the app's own private storage,
  /// this makes the saved PDF show up in the phone's file manager, and the
  /// picker itself is what grants write access, so no separate storage
  /// permission request is needed.
  Future<void> _download() async {
    final url = widget.certificate.fileUrl;
    if (url == null) return;

    setState(() => _isDownloading = true);
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}');
      }
      final savedPath = await FileSaver.instance.saveAs(
        name: widget.certificate.certificateNumber,
        bytes: response.bodyBytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );

      if (!mounted || savedPath == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Certificate saved to $savedPath')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not download certificate.')),
      );
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final certificate = widget.certificate;
    final isRejected = certificate.status == 'rejected';
    // A non-rejected certificate is expected to always carry a `fileUrl`,
    // but guard against it anyway rather than crashing on tap if the
    // backend ever returns one without a file.
    final fileUrl = certificate.fileUrl;
    final canOpen = !isRejected && fileUrl != null;

    final scheme = theme.colorScheme;
    final gold = AppTheme.goldFor(context);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: isRejected ? scheme.error : gold, width: 1.4),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        leading: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color:
                isRejected ? scheme.errorContainer : scheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            isRejected
                ? Icons.workspace_premium_outlined
                : Icons.workspace_premium_rounded,
            size: 28,
            color: isRejected ? scheme.error : gold,
          ),
        ),
        title:
            Text(certificate.courseTitle, style: theme.textTheme.titleMedium),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            isRejected
                ? certificate.rejectionReason ?? 'Rejected by admin.'
                : certificate.certificateNumber,
            style: (isRejected
                    ? theme.textTheme.bodyMedium
                    : theme.textTheme.labelMedium)
                ?.copyWith(color: isRejected ? scheme.error : null),
          ),
        ),
        trailing: !canOpen
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _isDownloading
                      ? const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.0),
                          ),
                        )
                      : IconButton(
                          tooltip: 'Download PDF',
                          icon: const Icon(Icons.download_rounded),
                          onPressed: _download,
                        ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
        onTap: !canOpen
            ? null
            : () => context.push(
                  '/course-content/document',
                  extra: CourseContentArgs(
                    url: fileUrl,
                    title: certificate.courseTitle,
                  ),
                ),
      ),
    );
  }
}
