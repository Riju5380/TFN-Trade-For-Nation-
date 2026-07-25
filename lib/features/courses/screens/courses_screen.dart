import 'package:flutter/material.dart';

/// Placeholder screen for the Courses tab (Bottom nav tab index 3).
///
/// Section for exploring and accessing purchased video/document courses,
/// exams, and completion certificates. Real content will be implemented in a future prompt.
class CoursesScreen extends StatelessWidget {
  /// Constructs a [CoursesScreen] placeholder widget.
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'Courses Screen',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
