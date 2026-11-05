import 'package:flutter/material.dart';
import 'tfn_app_bar.dart';

/// One titled section of a legal document (Terms, Privacy policy).
class LegalSection {
  /// Section heading, e.g. "1. About TFN".
  final String title;

  /// Section body text.
  final String body;

  /// Constructs a [LegalSection].
  const LegalSection(this.title, this.body);
}

/// A scrolling page for a legal document: the app bar with [title], a small
/// version pill, then every section. When [onAgree] is given, a fixed
/// "I Agree" button sits at the bottom.
///
/// Shared by the Terms & Conditions and Privacy policy screens so they look
/// and read the same.
class LegalPage extends StatelessWidget {
  /// The page title, shown in the app bar.
  final String title;

  /// The version label, e.g. "Version v1.3 · 15 Jul 2026".
  final String version;

  /// The document's sections, in order.
  final List<LegalSection> sections;

  /// Called when "I Agree" is tapped; `null` hides the button.
  final VoidCallback? onAgree;

  /// Constructs a [LegalPage].
  const LegalPage({
    super.key,
    required this.title,
    required this.version,
    required this.sections,
    this.onAgree,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: TfnAppBar(pageTitle: title),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        version,
                        style: TextStyle(
                          fontFamily: 'JetBrainsMono',
                          fontSize: 12,
                          color: colors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (final section in sections) ...[
                    Text(section.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      section.body,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.65,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                ],
              ),
            ),
            if (onAgree != null)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: colors.outlineVariant)),
                ),
                child: ElevatedButton(
                  onPressed: onAgree,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: const Text('I Agree'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
