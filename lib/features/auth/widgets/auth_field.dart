import 'package:flutter/material.dart';

/// The small label drawn above a form field ("Email address", "Password").
///
/// The redesign puts labels above the field instead of Material's floating
/// label inside the border, so this tiny widget keeps them all identical.
class AuthFieldLabel extends StatelessWidget {
  /// The label text.
  final String text;

  /// Constructs an [AuthFieldLabel].
  const AuthFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// A text field with its label above it, used on the login, signup, forgot
/// password and reset screens.
///
/// Wraps a plain [TextField] (so tests and autofill keep working) and gets
/// its rounded look from the app theme's input decoration.
class AuthField extends StatelessWidget {
  /// Label shown above the field.
  final String label;

  /// Controller for the entered text.
  final TextEditingController? controller;

  /// Placeholder shown while the field is empty.
  final String? hint;

  /// Keyboard to show (email, phone, name...).
  final TextInputType? keyboardType;

  /// Server or validation error shown under the field, if any.
  final String? errorText;

  /// Called whenever the text changes.
  final ValueChanged<String>? onChanged;

  /// Constructs an [AuthField].
  const AuthField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.keyboardType,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthFieldLabel(label),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          decoration: InputDecoration(hintText: hint, errorText: errorText),
        ),
      ],
    );
  }
}
