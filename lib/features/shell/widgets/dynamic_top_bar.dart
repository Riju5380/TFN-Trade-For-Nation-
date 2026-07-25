import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Dynamic top app bar displayed inside the shell navigation scaffold.
///
/// Updates its title depending on [currentIndex] (0: Home, 1: Forex, 2: Market,
/// 3: Courses, 4: News) while providing persistent action buttons for Wallet
/// and Profile screens accessible from all tabs.
class DynamicTopBar extends StatelessWidget implements PreferredSizeWidget {
  /// The active bottom nav tab index.
  final int currentIndex;

  /// Constructs a [DynamicTopBar] widget.
  const DynamicTopBar({
    super.key,
    required this.currentIndex,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  /// Returns the title string associated with tab index [index].
  String _getTitleForIndex(int index) {
    switch (index) {
      case 0:
        return 'Home';
      case 1:
        return 'Forex';
      case 2:
        return 'Market';
      case 3:
        return 'Courses';
      case 4:
        return 'News';
      default:
        return 'TFN';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        _getTitleForIndex(currentIndex),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.account_balance_wallet_outlined),
          tooltip: 'Wallet',
          onPressed: () => context.push('/wallet'),
        ),
        IconButton(
          icon: const Icon(Icons.person_outline),
          tooltip: 'Profile',
          onPressed: () => context.push('/profile'),
        ),
      ],
    );
  }
}
