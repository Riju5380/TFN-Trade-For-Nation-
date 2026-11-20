import 'package:flutter/material.dart';

/// Reusable password field widget providing password visibility toggle functionality.
///
/// Wraps a [TextField] with a suffix eye icon button that toggles password
/// text obscuration on and off.
class PasswordField extends StatefulWidget {
  /// Controller for managing the input text.
  final TextEditingController? controller;

  /// Label text displayed above or inside the field border.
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
    return TextField(
      controller: widget.controller,
      obscureText: _obscureText,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        labelText: widget.labelText,
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.lock_outline),
        border: const OutlineInputBorder(),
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
    );
  }
}
