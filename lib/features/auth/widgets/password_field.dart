import 'package:flutter/material.dart';
import '../../../core/widgets/app_text_field.dart';

/// Reusable password field with the label above it and an eye icon that
/// toggles password visibility, matching the approved redesign.
///
/// Wraps a [TextField] (so existing tests and focus handling keep working)
/// with an [AppFieldLabel] on top and a suffix eye [IconButton].
class PasswordField extends StatefulWidget {
  /// Controller for managing the input text.
  final TextEditingController? controller;

  /// Label shown above the field.
  final String labelText;

  /// Placeholder hint text displayed inside the empty field.
  final String hintText;

  /// Callback invoked whenever the input value changes.
  final ValueChanged<String>? onChanged;

  /// Constructs a [PasswordField] widget.
  const PasswordField({
    super.key,
    this.controller,
    this.labelText = 'Password',
    this.hintText = 'Enter password',
    this.onChanged,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscureText = true;

  /// Toggles visibility of password characters.
  void _toggleVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppFieldLabel(widget.labelText),
        TextField(
          controller: widget.controller,
          obscureText: _obscureText,
          onChanged: widget.onChanged,
          decoration: InputDecoration(
            hintText: widget.hintText,
            suffixIcon: IconButton(
              icon: Icon(
                _obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              tooltip: _obscureText ? 'Show password' : 'Hide password',
              onPressed: _toggleVisibility,
            ),
          ),
        ),
      ],
    );
  }
}
