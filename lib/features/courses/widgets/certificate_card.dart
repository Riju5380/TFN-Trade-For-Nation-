/// Widget for the Courses feature.
///
/// Shown on a purchased, fully-completed course's detail screen — reflects
/// the admin-approval gate on certificates from REQUIREMENTS.md §6.
library;

import 'package:flutter/material.dart';

/// Displays the certificate state for a completed course: pending admin
/// approval, or approved and downloadable.
class CertificateCard extends StatelessWidget {
  /// Whether the admin has approved this course's certificate.
  final bool approved;

  /// Phase 1 placeholder only: simulates the admin approving/un-approving
  /// the certificate so both states can be reviewed. Real approval happens
  /// in the (out-of-scope) Admin CRM panel — see ADMIN_CRM_NOTES.md.
  final VoidCallback onToggleDemoApproval;

  /// Constructs a [CertificateCard].
  const CertificateCard(
      {super.key, required this.approved, required this.onToggleDemoApproval});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: approved
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  approved
                      ? Icons.workspace_premium_rounded
                      : Icons.hourglass_top_rounded,
                  color: approved
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    approved
                        ? 'Certificate approved'
                        : 'Certificate pending admin approval',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              approved
                  ? 'Your certificate has been approved. Download isn\'t available yet.'
                  : "You've completed every module — the admin needs to approve your "
                      "certificate before it becomes available.",
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (approved)
                  // Disabled for now — real certificate file generation/
                  // download isn't wired up yet.
                  Tooltip(
                    message: 'Certificate download isn\'t available yet',
                    child: FilledButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Download'),
                    ),
                  ),
                const Spacer(),
                // Phase 1 demo affordance only — not part of the real product UI.
                // Flexible so its label shrinks (ellipsis) instead of overflowing
                // the row on narrow screens when the Download button is also shown.
                Flexible(
                  child: TextButton(
                    onPressed: onToggleDemoApproval,
                    child: Text(
                      approved ? 'Demo: revoke approval' : 'Demo: approve now',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
