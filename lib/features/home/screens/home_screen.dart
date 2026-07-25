import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Placeholder screen for the Home tab (Bottom nav tab index 0).
///
/// Home is a quick-action launcher screen providing shortcuts to key sections of
/// the app. Real layout will be implemented in a future prompt.
class HomeScreen extends StatelessWidget {
  /// Constructs a [HomeScreen] placeholder widget.
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Home Screen',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 32),

              // TEMPORARY PHASE 1 DEBUG SECTION:
              // Provides quick entry points to review Auth screens during Phase 1.
              // Will be removed in Phase 2 when real auth-gated routing is implemented.
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      '🛠️ Phase 1 Auth Preview',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Temporary entry points for reviewing Auth screen UI',
                      style: TextStyle(fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => context.push('/login'),
                          icon: const Icon(Icons.login),
                          label: const Text('Login'),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => context.push('/signup'),
                          icon: const Icon(Icons.person_add_outlined),
                          label: const Text('Sign Up'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
