import 'package:flutter/material.dart';
import 'tfn_app_bar.dart';

/// Reusable placeholder screen for features under development.
///
/// Displays an [AppBar] with the specified [title] and a "Coming Soon" body
/// indicating that the feature is pending product decision/requirements finalization.
class ComingSoonScreen extends StatelessWidget {
  /// The title of the feature displayed in the app bar (if shown) and message body.
  final String title;

  /// Whether to render this screen's own [AppBar].
  ///
  /// Set to `false` when embedding this screen as a bottom-nav tab's body
  /// (e.g. the Community Chat tab), since [MainShellScreen] already provides
  /// a [DynamicTopBar] — showing both would stack two app bars.
  final bool showAppBar;

  /// Constructs a [ComingSoonScreen] with the given feature [title].
  const ComingSoonScreen({
    super.key,
    required this.title,
    this.showAppBar = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: showAppBar ? TfnAppBar(pageTitle: title) : null,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24.0),
                decoration: BoxDecoration(
                  color:
                      theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.construction_rounded,
                  size: 64,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'This feature is coming soon! Requirements and workflows for $title '
                'will be finalized following upcoming product discussions.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
