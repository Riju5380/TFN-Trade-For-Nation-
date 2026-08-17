import 'package:flutter/material.dart';

/// Shared top app bar: a primary row with the app logo + "TFN" / "trade for
/// nation" branding, optionally followed by a secondary row showing the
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
      titleSpacing: 12,
      // The back button (when needed) lives in the secondary row instead,
      // so the branded row never shows one.
      automaticallyImplyLeading: pageTitle == null,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // `icon.png` (not `logo_foreground.png`, which bakes in an opaque
          // white background) is the one with real transparency, so it
          // blends into the top bar instead of showing a white square.
          Image.asset(
            'assets/icon/icon.png',
            height: 46,
            width: 46,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TFN',
                style: theme.appBarTheme.titleTextStyle?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'trade for nation',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: actions,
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
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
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
