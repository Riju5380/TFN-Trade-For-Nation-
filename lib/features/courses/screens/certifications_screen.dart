/// Certifications screen — reachable from Home's "Certifications" quick action.
///
/// Per REQUIREMENTS.md §6, a course's certificate only becomes available
/// once the admin has approved it. This screen lists exactly those
/// admin-approved certificates — not every completed course, and not every
/// purchased course, only the ones actually cleared for download.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/course_model.dart';
import '../providers/courses_provider.dart';

/// Displays every course whose certificate has been admin-approved.
class CertificationsScreen extends ConsumerWidget {
  /// Constructs a [CertificationsScreen].
  const CertificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final approvedCourses = ref
        .watch(coursesProvider)
        .where((course) => course.isPurchased && course.certificateApproved)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Certifications')),
      body: approvedCourses.isEmpty
          ? const _EmptyState()
          : ListView.separated(
              padding: const EdgeInsets.all(16.0),
              itemCount: approvedCourses.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _CertificateTile(course: approvedCourses[index]),
            ),
    );
  }
}

/// Shown when the user has no admin-approved certificates yet.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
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
              child: Icon(Icons.workspace_premium_outlined,
                  size: 64, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 24),
            Text(
              'No certificates yet',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Complete a purchased course and wait for admin approval to see '
              'your certificate here.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// One approved-certificate row: course title, instructor, and a Download action.
class _CertificateTile extends StatelessWidget {
  final Course course;

  const _CertificateTile({required this.course});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(12.0),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(Icons.workspace_premium_rounded,
              color: theme.colorScheme.primary),
        ),
        title: Text(course.title, style: theme.textTheme.titleSmall),
        subtitle: Text('${course.category} · ${course.instructor}',
            style: theme.textTheme.bodySmall),
        // Disabled for now — real certificate file generation/download
        // isn't wired up yet. The tile itself has no onTap either: a
        // disabled trailing button still lets taps fall through to a
        // ListTile's own onTap, and navigating to '/courses/detail' from
        // here (outside the Courses tab's navigator) crashes go_router —
        // so this row is fully non-interactive rather than partially disabled.
        trailing: const IconButton(
          icon: Icon(Icons.download_rounded),
          tooltip: 'Certificate download isn\'t available yet',
          onPressed: null,
        ),
      ),
    );
  }
}
