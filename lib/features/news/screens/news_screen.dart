import 'package:flutter/material.dart';

/// Placeholder screen for the News tab (Bottom nav tab index 4).
///
/// Section for admin-approved financial news feed (video, image, and text posts).
/// Real content will be implemented in a future prompt.
class NewsScreen extends StatelessWidget {
  /// Constructs a [NewsScreen] placeholder widget.
  const NewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'News Screen',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
