import 'package:flutter/material.dart';
import 'tfn_pill_chip.dart';

/// A horizontally scrolling row of pill chips: "All" first, then one per
/// category. Shared by the Courses and News category filters.
///
/// The row only draws and reports taps; the screens decide what a selection
/// does (both trigger a fresh server fetch).
class TfnCategoryChipRow extends StatelessWidget {
  /// Display names of the categories, in order (without "All").
  final List<String> names;

  /// Ids matching [names] one-to-one.
  final List<int> ids;

  /// The selected category id, or `null` when "All" is selected.
  final int? selectedId;

  /// Called with the tapped category's id, or `null` for "All".
  final ValueChanged<int?> onSelected;

  /// Constructs a [TfnCategoryChipRow].
  const TfnCategoryChipRow({
    super.key,
    required this.names,
    required this.ids,
    required this.selectedId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          TfnPillChip(
            label: 'All',
            selected: selectedId == null,
            onTap: () => onSelected(null),
          ),
          for (var i = 0; i < names.length; i++) ...[
            const SizedBox(width: 10),
            TfnPillChip(
              label: names[i],
              selected: selectedId == ids[i],
              onTap: () => onSelected(ids[i]),
            ),
          ],
        ],
      ),
    );
  }
}
