import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../legal_content.dart';

/// Shows a [LegalDocument] (Terms & Conditions, later Privacy Policy) as a
/// scrollable page: version chip, then each numbered section.
///
/// When [showAgreeButton] is true, a sticky "I Agree" button is pinned to the
/// bottom; pressing it closes the page and returns `true` to whoever opened
/// it (the Login/Signup "I agree" checkbox uses that to tick itself).
class LegalDocumentScreen extends StatelessWidget {
  /// The document to display.
  final LegalDocument document;

  /// Whether to show the sticky "I Agree" button.
  final bool showAgreeButton;

  /// Constructs a [LegalDocumentScreen].
  const LegalDocumentScreen({
    super.key,
    required this.document,
    this.showAgreeButton = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: TfnAppBar(pageTitle: document.title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        children: [
          // Version chip, top-left.
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppTheme.radiusFull),
              ),
              child: Text(
                'Version ${document.versionLabel}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          for (final section in document.sections) ...[
            Text(section.heading, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 10),
            Text(
              section.body,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 28),
          ],
        ],
      ),
      bottomNavigationBar: showAgreeButton
          ? Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => context.pop(true),
                    child: const Text('I Agree'),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
