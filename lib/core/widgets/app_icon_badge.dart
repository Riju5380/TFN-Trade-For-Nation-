import 'package:flutter/material.dart';

/// A rounded square tinted chip holding one icon, shown above the headline on
/// the OTP, Forgot Password, New Password and Success screens.
class AppIconBadge extends StatelessWidget {
  /// The icon to show.
  final IconData icon;

  /// Chip width/height in logical pixels.
  final double size;

  /// Constructs an [AppIconBadge].
  const AppIconBadge({super.key, required this.icon, this.size = 64});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.31),
      ),
      child: Icon(icon, size: size * 0.47, color: colors.primary),
    );
  }
}
