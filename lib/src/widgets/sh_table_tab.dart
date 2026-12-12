import 'package:material_ui/material_ui.dart';

import '../sh_table_theme.dart';

/// A single page-number tab used by the pagination bar.
class SHTableTab extends StatelessWidget {
  /// The page number this tab represents.
  final int page;

  /// Whether this tab is the active page.
  final bool selected;

  /// Theme providing the tab colors and size.
  final SHTableTheme theme;

  /// Called when the tab is tapped.
  final VoidCallback onTap;

  const SHTableTab({
    super.key,
    required this.page,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(theme.borderRadius + 4),
      child: Container(
        alignment: Alignment.center,
        height: theme.tabSize,
        width: theme.tabSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(theme.borderRadius + 4),
          border: Border.all(color: theme.tabBorderColor),
          color: selected ? theme.tabSelectedColor : theme.tabUnselectedColor,
        ),
        child: Text(
          '$page',
          style: TextStyle(
            fontFamily: theme.fontFamily,
            color: selected
                ? theme.tabSelectedTextColor
                : theme.tabUnselectedTextColor,
          ),
        ),
      ),
    );
  }
}
