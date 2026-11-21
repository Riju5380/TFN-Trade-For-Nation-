import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Shared top app bar: a primary row with the app logo tile + "TFN" / "Trade
/// For Nation" branding, optionally followed by a secondary row showing the
/// current page's own title with a back button.
///
/// The primary row is identical on every screen (including the 4 main tabs
/// via `DynamicTopBar`) so the app reads as one consistent brand everywhere.
/// Screens reached by pushing a route (Certifications, Profile, Course
/// Detail, Exam, etc.) pass [pageTitle] to get the secondary row underneath,
/// which is where the back button lives — the primary row never shows one,
/// even when pushed, so branding stays visually constant.
class TfnAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Trailing widgets shown on the primary row's right (e.g. the Support
  /// button and the profile avatar on the 4 main tabs). Spacing between
  /// them and the screen edge is added by the bar itself.
  final List<Widget> actions;

  /// This screen's own title, shown in the secondary row below the branded
  /// primary row, alongside a back button. `null` on the 4 main tabs, which
  /// have no page-specific title of their own.
  final String? pageTitle;

  /// Optional widgets at the right end of the secondary (page title) row,
  /// such as a "copy all" icon button. Ignored when [pageTitle] is `null`.
  final List<Widget> pageActions;

  /// Constructs a [TfnAppBar].
  const TfnAppBar({
    super.key,
    this.actions = const [],
    this.pageTitle,
    this.pageActions = const [],
  });

  static const double _primaryHeight = 64;
  static const double _secondaryHeight = 48;

  @override
  Size get preferredSize => Size.fromHeight(
        _primaryHeight + (pageTitle == null ? 0 : _secondaryHeight),
      );

  /// The rounded logo tile on the bar's left. Uses `icon.png`, the logo file
  /// with a real transparent background, so it sits cleanly on the tile.
  Widget _logoTile(ColorScheme scheme) {
    return Container(
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Image.asset('assets/icon/icon.png', fit: BoxFit.contain),
    );
  }

  /// Puts [actions] in a row with even gaps and a right-hand margin.
  List<Widget> _spacedActions() {
    return [
      for (final action in actions) ...[action, const SizedBox(width: 10)],
      const SizedBox(width: 6),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pageTitle = this.pageTitle;

    return AppBar(
      toolbarHeight: _primaryHeight,
      titleSpacing: 16,
      // The back button (when needed) lives in the secondary row instead,
      // so the branded row never shows one.
      automaticallyImplyLeading: false,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _logoTile(scheme),
          const SizedBox(width: 12),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TFN',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 16,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Trade For Nation',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: _spacedActions(),
      bottom: pageTitle == null
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(_secondaryHeight),
              child: Container(
                height: _secondaryHeight,
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    const BackButton(),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        pageTitle,
                        style: theme.textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...pageActions,
                    if (pageActions.isNotEmpty) const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
    );
  }
}
