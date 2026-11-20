/// Widget for the Courses feature.
///
/// Shown on a completed course's detail screen once [Course.courseCompleted]
/// is true. `GET /certificates` (§5.11) never returns a still-pending
/// certificate — there is no real "pending" state to show here, only a
/// pointer to go check the Certifications tab once an admin approves it.
library;

import 'package:flutter/material.dart';

/// A static banner telling the user their certificate is generated and
/// waiting on admin approval — no pending/approved toggle, since the app
/// has no visibility into that state until approval actually happens.
class CertificateCard extends StatelessWidget {
  /// Constructs a [CertificateCard].
  const CertificateCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(Icons.workspace_premium_rounded,
                color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Course completed! Check your Certificates tab for your '
                'certificate once it\'s approved.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
