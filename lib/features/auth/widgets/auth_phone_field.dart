import 'package:flutter/material.dart';
import 'auth_field.dart';
import 'country_code_picker.dart';

/// A phone number input: the country-code button (flag + dial code) next to
/// the number field, with an optional label above.
///
/// Used by Login (phone mode), Signup, Forgot Password and Contact Support so
/// the combination looks and behaves the same everywhere. The caller keeps
/// the selected country and combines it with the typed number itself.
class AuthPhoneField extends StatelessWidget {
  /// Label shown above the row. Pass `null` for forms that show only a hint.
  final String? label;

  /// Controller for the typed number (without the country code).
  final TextEditingController controller;

  /// Placeholder inside the number field.
  final String hint;

  /// The currently selected country.
  final CountryCode country;

  /// Called when the user picks another country.
  final ValueChanged<CountryCode> onCountryChanged;

  /// Server or validation error shown under the number field, if any.
  final String? errorText;

  /// Constructs an [AuthPhoneField].
  const AuthPhoneField({
    super.key,
    this.label,
    required this.controller,
    this.hint = '10-digit number',
    required this.country,
    required this.onCountryChanged,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) AuthFieldLabel(label!),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CountryCodePicker(
              initialCountry: country,
              onChanged: onCountryChanged,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.phone,
                decoration:
                    InputDecoration(hintText: hint, errorText: errorText),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
