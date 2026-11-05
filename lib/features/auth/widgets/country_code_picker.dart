import 'package:flutter/material.dart';

/// Simple model representing a country's flag emoji, country name, and dial code.
class CountryCode {
  /// Flag emoji representing the country.
  final String flag;

  /// Full English name of the country.
  final String name;

  /// International phone dial code (e.g. "+91").
  final String dialCode;

  /// Constructs a [CountryCode] instance.
  const CountryCode({
    required this.flag,
    required this.name,
    required this.dialCode,
  });
}

/// Popular predefined country dial codes for the country code picker.
///
/// Default selected country is India (+91) per TFN app design defaults.
const List<CountryCode> defaultCountries = [
  CountryCode(flag: '🇮🇳', name: 'India', dialCode: '+91'),
  CountryCode(flag: '🇺🇸', name: 'United States', dialCode: '+1'),
  CountryCode(flag: '🇬🇧', name: 'United Kingdom', dialCode: '+44'),
  CountryCode(flag: '🇦🇪', name: 'United Arab Emirates', dialCode: '+971'),
  CountryCode(flag: '🇸🇬', name: 'Singapore', dialCode: '+65'),
  CountryCode(flag: '🇨🇦', name: 'Canada', dialCode: '+1'),
  CountryCode(flag: '🇦🇺', name: 'Australia', dialCode: '+61'),
];

/// Reusable country code picker widget displaying selected country dial code and flag.
///
/// Tapping opens a bottom sheet selector to choose a country. Defaults to India (+91).
class CountryCodePicker extends StatefulWidget {
  /// Currently selected country code.
  final CountryCode initialCountry;

  /// Callback invoked when the user selects a new country from the bottom sheet.
  final ValueChanged<CountryCode>? onChanged;

  /// Constructs a [CountryCodePicker] widget.
  const CountryCodePicker({
    super.key,
    this.initialCountry =
        const CountryCode(flag: '🇮🇳', name: 'India', dialCode: '+91'),
    this.onChanged,
  });

  @override
  State<CountryCodePicker> createState() => _CountryCodePickerState();
}

class _CountryCodePickerState extends State<CountryCodePicker> {
  late CountryCode _selectedCountry;

  @override
  void initState() {
    super.initState();
    _selectedCountry = widget.initialCountry;
  }

  /// Displays modal bottom sheet to select from available country dial codes.
  void _showCountryPickerBottomSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Select Country Code',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: defaultCountries.length,
                  itemBuilder: (BuildContext context, int index) {
                    final country = defaultCountries[index];
                    final isSelected =
                        country.dialCode == _selectedCountry.dialCode &&
                            country.name == _selectedCountry.name;
                    return ListTile(
                      leading: Text(country.flag,
                          style: const TextStyle(fontSize: 24)),
                      title: Text(country.name),
                      trailing: Text(
                        country.dialCode,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                      ),
                      selected: isSelected,
                      onTap: () {
                        setState(() {
                          _selectedCountry = country;
                        });
                        widget.onChanged?.call(country);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: _showCountryPickerBottomSheet,
      borderRadius: BorderRadius.circular(12),
      // Styled like the app's text fields (same fill, border and radius, and
      // a matching 54px height) so it sits flush beside the phone number.
      child: Container(
        height: 54,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_selectedCountry.flag, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 6),
            Text(
              _selectedCountry.dialCode,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
    );
  }
}
