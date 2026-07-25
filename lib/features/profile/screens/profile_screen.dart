import 'package:flutter/material.dart';

/// Top-level Profile screen reachable from the persistent top bar icon across all tabs.
///
/// Displays user settings, account info, security settings, and app preferences.
/// Real content will be implemented in a future prompt.
class ProfileScreen extends StatelessWidget {
  /// Constructs a [ProfileScreen] placeholder widget.
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: const Center(
        child: Text(
          'Profile Screen',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
