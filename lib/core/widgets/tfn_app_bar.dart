import 'package:flutter/material.dart';

/// Shared top app bar: a primary row with the app logo + "TFN" / "Trade For
/// Nation" branding, optionally followed by a secondary row showing the
/// current page's own title with a back button.
///
/// The primary row is identical on every screen (including the 5 main tabs
/// via `DynamicTopBar`) so the app reads as one consistent brand everywhere.
/// Screens reached by pushing a route (Certifications, Profile, Course
/// Detail, Exam, etc.) pass [pageTitle] to get the secondary row underneath,
/// which is where the back button lives — the primary row never shows one,
/// even when pushed, so branding stays visually constant.
class TfnAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Trailing action icons shown on the primary row's right (e.g. Wallet/
  /// Notification/Profile on the 5 main tabs).
  final List<Widget> actions;

  /// This screen's own title, shown in the secondary row below the branded
  /// primary row, alongside a back button. `null` on the 5 main tabs, which
  /// have no page-specific title of their own.
  final String? pageTitle;

  /// Constructs a [TfnAppBar].
  const TfnAppBar({super.key, this.actions = const [], this.pageTitle});

  static const double _primaryHeight = 64;
  static const double _secondaryHeight = 48;

  @override
  Size get preferredSize => Size.fromHeight(
        _primaryHeight + (pageTitle == null ? 0 : _secondaryHeight),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pageTitle = this.pageTitle;

    return AppBar(
      toolbarHeight: _primaryHeight,
      titleSpacing: 16,
      // The back button (when needed) lives in the secondary row instead,
      // so the branded row never shows one.
      automaticallyImplyLeading: pageTitle == null,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The logo sits on a small rounded tile (same look as the splash
          // and the default course/news banner).
          Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Image.asset(
              'assets/images/tfn_logo.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TFN',
                  style: theme.appBarTheme.titleTextStyle?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    height: 1.1,
                  ),
                ),
                Text(
                  'Trade For Nation',
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      // Round action buttons, 8px apart, with 16px to the screen edge.
      actions: [
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  actions[i],
                ],
              ],
            ),
          ),
      ],
      bottom: pageTitle == null
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(_secondaryHeight),
              child: Container(
                height: _secondaryHeight,
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    const BackButton(),
                    Expanded(
                      child: Text(
                        pageTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 19,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
