import 'package:flutter/material.dart';
import 'auth_field.dart';

/// Reusable password field with a label above it and a show/hide eye button.
///
/// Wraps a [TextField] with a suffix eye icon button that toggles password
/// text obscuration on and off.
class PasswordField extends StatefulWidget {
  /// Controller for managing the input text.
  final TextEditingController? controller;

  /// Label text displayed above the field.
  final String labelText;

  /// Placeholder hint text displayed inside the empty field.
  final String hintText;

  /// Callback invoked whenever the input value changes.
  final ValueChanged<String>? onChanged;

  /// Error shown under the field, if any.
  final String? errorText;

  /// Constructs a [PasswordField] widget.
  const PasswordField({
    super.key,
    this.controller,
    this.labelText = 'Password',
    this.hintText = 'Enter password',
    this.onChanged,
    this.errorText,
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
        AuthFieldLabel(widget.labelText),
        TextField(
          controller: widget.controller,
          obscureText: _obscureText,
          onChanged: widget.onChanged,
          decoration: InputDecoration(
            hintText: widget.hintText,
            errorText: widget.errorText,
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
