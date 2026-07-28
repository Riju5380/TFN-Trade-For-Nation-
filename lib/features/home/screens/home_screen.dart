import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/quick_action_block.dart';

/// Quick-action launcher screen for the Home tab (Bottom nav tab index 0).
///
/// Serves as a pure launcher providing direct access grid tiles to key app features:
/// - Virtual Trading (featured full-width block spanning 2 columns, navigates to Market tab)
/// - Courses (navigates to Courses tab)
/// - Live Calls (navigates to top-level placeholder route)
/// - News (navigates to News tab)
/// - IPOs (navigates to top-level placeholder route)
/// - Community Chat (navigates to top-level placeholder route)
/// - Certifications (navigates to top-level placeholder route)
class HomeScreen extends StatelessWidget {
  /// Constructs a [HomeScreen] quick-action launcher widget.
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 6 standard quick-action grid launcher items positioned below the main Virtual Trading block
    final List<Map<String, dynamic>> secondaryQuickActions = [
      {
        'label': 'Courses',
        'icon': Icons.school_rounded,
        'onTap': () => context.go('/courses'),
      },
      {
        'label': 'Live Calls',
        'icon': Icons.record_voice_over_rounded,
        'onTap': () => context.push('/live-calls'),
      },
      {
        'label': 'News',
        'icon': Icons.newspaper_rounded,
        'onTap': () => context.go('/news'),
      },
      {
        'label': 'IPOs',
        'icon': Icons.rocket_launch_rounded,
        'onTap': () => context.push('/ipos'),
      },
      {
        'label': 'Community Chat',
        'icon': Icons.forum_rounded,
        'onTap': () => context.push('/community-chat'),
      },
      {
        'label': 'Certifications',
        'icon': Icons.workspace_premium_rounded,
        'onTap': () => context.push('/certifications'),
      },
    ];

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quick Actions',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              // Full-width (2 blocks size) Virtual Trading block at the top
              SizedBox(
                width: double.infinity,
                height: 125,
                child: QuickActionBlock(
                  label: 'Virtual Trading',
                  icon: Icons.candlestick_chart_rounded,
                  onTap: () => context.go('/market'),
                ),
              ),
              const SizedBox(height: 16),
              // 2-column grid for the remaining 6 quick action blocks
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.15,
                ),
                itemCount: secondaryQuickActions.length,
                itemBuilder: (context, index) {
                  final action = secondaryQuickActions[index];
                  return QuickActionBlock(
                    label: action['label'] as String,
                    icon: action['icon'] as IconData,
                    onTap: action['onTap'] as VoidCallback,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
