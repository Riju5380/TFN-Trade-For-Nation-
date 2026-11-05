import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The "I agree to the Terms & Conditions" row used on Log In and Sign Up.
///
/// The words "Terms & Conditions" are a link that opens the `/terms` page.
/// If the user taps "I Agree" there, the box is ticked for them via
/// [onChanged]; going back leaves it as it was.
class TermsCheckboxRow extends StatelessWidget {
  /// Whether the box is currently ticked.
  final bool value;

  /// Called with the new value when the box is toggled, or with `true` when
  /// the user accepts from the Terms page.
  final ValueChanged<bool> onChanged;

  /// Constructs a [TermsCheckboxRow].
  const TermsCheckboxRow({
    super.key,
    required this.value,
    required this.onChanged,
  });

  /// Opens the Terms page and ticks the box if the user agrees there.
  Future<void> _openTerms(BuildContext context) async {
    final accepted = await context.push<bool>('/terms');
    if (accepted == true) onChanged(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Checkbox(
          value: value,
          onChanged: (checked) => onChanged(checked ?? false),
        ),
        const Text('I agree to the '),
        InkWell(
          onTap: () => _openTerms(context),
          child: Padding(
            // Vertical padding makes the tap target tall enough for a thumb.
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Terms & Conditions',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
                decorationColor: theme.colorScheme.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
