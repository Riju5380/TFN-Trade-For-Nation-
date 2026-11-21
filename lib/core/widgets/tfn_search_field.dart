import 'package:flutter/material.dart';

/// The rounded search box at the top of the Courses and News tabs: a
/// magnifier on the left, a hint, and a clear (x) button once text is typed.
///
/// A thin wrapper over [TextField] (so tests can still `enterText` into it)
/// that takes its look from the app theme's input decoration.
class TfnSearchField extends StatelessWidget {
  /// Controller holding the typed text.
  final TextEditingController controller;

  /// Hint shown while empty, e.g. "Search courses".
  final String hint;

  /// Called whenever the text changes.
  final ValueChanged<String> onChanged;

  /// Called when the clear button is pressed (after the text is cleared).
  final VoidCallback onCleared;

  /// Constructs a [TfnSearchField].
  const TfnSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onCleared,
  });

  @override
  Widget build(BuildContext context) {
    // Listens to the controller itself so the clear button appears and
    // disappears exactly as the user types, without waiting for the parent
    // screen to rebuild.
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Icon(Icons.search_rounded, size: 22),
          ),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () {
                    controller.clear();
                    onCleared();
                  },
                ),
        ),
      ),
    );
  }
}
