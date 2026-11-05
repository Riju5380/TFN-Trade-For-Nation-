import 'package:flutter/material.dart';

/// The search box used at the top of the Courses and News lists.
///
/// [query] is the current search text kept by the screen's provider; the box
/// mirrors it, so clearing the search from elsewhere also empties the box.
/// [onChanged] reports typing and [onClear] the clear (x) button.
///
/// Also fixes a focus quirk: Android's Back button only hides the keyboard,
/// which would leave the box focused and still looking "active". So when the
/// keyboard goes away this takes focus off the box, and tapping anywhere else
/// on the page does the same.
class AppSearchField extends StatefulWidget {
  /// Placeholder text, e.g. "Search courses".
  final String hint;

  /// The current search text (the source of truth lives in a provider).
  final String query;

  /// Called with the new text as the user types.
  final ValueChanged<String> onChanged;

  /// Called when the clear (x) button is tapped.
  final VoidCallback onClear;

  /// Constructs an [AppSearchField].
  const AppSearchField({
    super.key,
    required this.hint,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField>
    with WidgetsBindingObserver {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  /// Whether the keyboard was showing at the last screen-size change.
  bool _keyboardWasUp = false;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.query;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Drops focus once the keyboard has gone away (see the class comment).
  @override
  void didChangeMetrics() {
    final keyboardUp = View.of(context).viewInsets.bottom > 0;
    if (_keyboardWasUp && !keyboardUp && _focusNode.hasFocus) {
      _focusNode.unfocus();
    }
    _keyboardWasUp = keyboardUp;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Keep the text in sync if the query was changed from elsewhere.
    if (_controller.text != widget.query) {
      _controller.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }

    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      // Tapping anywhere else on the page also leaves the search box.
      onTapOutside: (_) => _focusNode.unfocus(),
      style: theme.textTheme.bodyMedium,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        isDense: true,
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: widget.query.isNotEmpty
            ? IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _controller.clear();
                  widget.onClear();
                },
              )
            : null,
      ),
    );
  }
}
