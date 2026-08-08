/// Detail screen for a single course in TFN (Trade For Nation).
///
/// Shows description, module checklist, exams, ratings & reviews, and either
/// a Buy button (not purchased) or progress + certificate state (purchased),
/// per REQUIREMENTS.md §6.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/course_model.dart';
import '../providers/courses_provider.dart';
import '../widgets/certificate_card.dart';
import '../widgets/module_tile.dart';
import '../widgets/rating_stars.dart';

/// Displays full detail for a selected [Course], kept live via [coursesProvider]
/// so purchase/module/certificate actions reflect immediately.
class CourseDetailScreen extends ConsumerWidget {
  /// The course passed via router extras, used only to look up its id.
  final Course course;

  /// Constructs a [CourseDetailScreen] for the given [course].
  const CourseDetailScreen({super.key, required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(coursesProvider);
    final liveCourse =
        courses.firstWhere((c) => c.id == course.id, orElse: () => course);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Course Detail')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                liveCourse.thumbnailUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: theme.colorScheme.surfaceContainerHigh,
                  child: Icon(Icons.broken_image,
                      size: 48, color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8.0, vertical: 3.0),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4.0),
                    ),
                    child: Text(
                      liveCourse.category,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: theme.colorScheme.primary),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(liveCourse.title, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text('by ${liveCourse.instructor}',
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  RatingStars(
                      rating: liveCourse.rating,
                      reviewCount: liveCourse.reviewCount),
                  const Divider(height: 32),
                  Text(liveCourse.description,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.6)),
                  const SizedBox(height: 24),
                  if (liveCourse.isPurchased && liveCourse.isCompleted) ...[
                    CertificateCard(
                      approved: liveCourse.certificateApproved,
                      onToggleDemoApproval: () => ref
                          .read(coursesProvider.notifier)
                          .toggleCertificateApproval(liveCourse.id),
                    ),
                    const SizedBox(height: 24),
                  ],
                  _SectionHeader(
                      title: 'Modules (${liveCourse.modules.length})'),
                  ...liveCourse.modules.map(
                    (module) => ModuleTile(
                      module: module,
                      onToggle: liveCourse.isPurchased
                          ? () => ref
                              .read(coursesProvider.notifier)
                              .toggleModuleCompletion(liveCourse.id, module.id)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SectionHeader(title: 'Exams (${liveCourse.exams.length})'),
                  ...liveCourse.exams.map(
                    (exam) => ListTile(
                      leading: Icon(exam.passed
                          ? Icons.check_circle_rounded
                          : Icons.quiz_outlined),
                      title: Text(exam.title),
                      subtitle: Text('${exam.questionCount} questions'),
                      trailing: exam.passed ? const Text('Passed') : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (liveCourse.reviews.isNotEmpty) ...[
                    const _SectionHeader(title: 'Ratings & Reviews'),
                    ...liveCourse.reviews.map(
                      (review) => ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(review.reviewerName),
                        subtitle: Text(review.comment),
                        trailing: RatingStars(rating: review.rating),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: liveCourse.isPurchased
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: FilledButton(
                  onPressed: () => ref
                      .read(coursesProvider.notifier)
                      .purchaseCourse(liveCourse.id),
                  child: Text(
                      'Buy Course — ₹${liveCourse.price.toStringAsFixed(0)}'),
                ),
              ),
            ),
    );
  }
}

/// Bold section label used between the description, modules, exams, and
/// reviews sections on the detail screen.
class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}
