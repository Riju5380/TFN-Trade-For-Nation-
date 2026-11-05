import 'package:flutter/material.dart';

/// Centered TFN emblem + title + optional subtitle, used at the top of the
/// auth screens (Log in, Splash) per the approved redesign.
///
/// The emblem is a 512px copy of the full logo (`assets/images/tfn_logo.png`)
/// rather than the 3.6 MB launcher icon, so it loads instantly.
class AppLogoHeader extends StatelessWidget {
  /// Headline shown under the emblem (e.g. "Welcome Back").
  final String title;

  /// Optional muted line under [title].
  final String? subtitle;

  /// Emblem width/height in logical pixels.
  final double logoSize;

  /// Constructs an [AppLogoHeader].
  const AppLogoHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.logoSize = 84,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Image.asset(
          'assets/images/tfn_logo.png',
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
          semanticLabel: 'Trade For Nation logo',
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineLarge?.copyWith(fontSize: 28),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
