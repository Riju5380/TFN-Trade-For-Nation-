import 'package:flutter/material.dart';

/// Small muted label shown above a form field, as in the approved redesign
/// (labels sit above the field instead of floating inside its border).
class AppFieldLabel extends StatelessWidget {
  /// The label text.
  final String text;

  /// Constructs an [AppFieldLabel].
  const AppFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w500,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A [TextField] with its label above it ([AppFieldLabel]) and the hint
/// inside, matching the redesign. Styling (fill, radius, focus color) comes
/// from the app-wide `inputDecorationTheme`, so this only adds the label.
class AppTextField extends StatelessWidget {
  /// Label shown above the field. Leave null to render the bare field
  /// (e.g. next to a country-code picker that has its own label row).
  final String? label;

  /// Placeholder text inside the empty field.
  final String? hintText;

  /// Controller for the field's text.
  final TextEditingController? controller;

  /// Keyboard to show (email, phone, ...).
  final TextInputType? keyboardType;

  /// Called whenever the text changes.
  final ValueChanged<String>? onChanged;

  /// Optional widget at the end of the field (e.g. a status icon).
  final Widget? suffixIcon;

  /// Optional error message shown under the field in the error color.
  final String? errorText;

  /// Constructs an [AppTextField].
  const AppTextField({
    super.key,
    this.label,
    this.hintText,
    this.controller,
    this.keyboardType,
    this.onChanged,
    this.suffixIcon,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) AppFieldLabel(label!),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hintText,
            suffixIcon: suffixIcon,
            errorText: errorText,
          ),
        ),
      ],
    );
  }
}
