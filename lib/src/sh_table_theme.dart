import 'package:material_ui/material_ui.dart';

/// Visual configuration for an [SHTable].
///
/// Every color, the font family and the key sizing values are exposed here so
/// the table can be themed to match any app without editing the widgets. Use
/// [SHTableTheme.copyWith] to tweak a few values, or the [SHTableTheme.light]
/// and [SHTableTheme.dark] presets as a starting point.
@immutable
class SHTableTheme {
  /// Background color of the header row.
  final Color headingRowColor;

  /// Text color used for header labels (and the index header).
  final Color headingTextColor;

  /// Background color of a selected (checked) data row.
  final Color selectedRowColor;

  /// Background color of an unselected data row.
  ///
  /// Ignored for a given row when [rowColors] is set (non-null and
  /// non-empty).
  final Color rowColor;

  /// Optional list of colors cycled through for unselected row backgrounds
  /// -- e.g. `[Colors.white, Colors.grey.shade100]` for even/odd zebra
  /// striping, or any longer list for a repeating N-color pattern.
  ///
  /// Each row picks `rowColors[globalIndex % rowColors.length]`, where
  /// `globalIndex` is the row's 0-based position across the full (filtered)
  /// row set, not just the visible page -- so the pattern stays continuous
  /// across page boundaries. When `null` or empty, every unselected row uses
  /// the plain [rowColor] instead.
  ///
  /// Selected (checked) rows are unaffected: they always use
  /// [selectedRowColor], exactly as when [rowColors] isn't set.
  final List<Color>? rowColors;

  /// Background color of an unselected row while the pointer hovers over it.
  ///
  /// Only takes effect when the row is interactive, i.e. when
  /// `SHTable.onRowTap` is set. Selected (checked) rows keep
  /// [selectedRowColor] even while hovered.
  final Color hoverRowColor;

  /// Text color inside a selected row.
  final Color selectedTextColor;

  /// Text color inside an unselected row.
  final Color rowTextColor;

  /// Text color inside a row for which `SHTable.isRowMuted` returns `true`.
  final Color mutedTextColor;

  /// Fill color of checkboxes (header and per-row).
  final Color checkboxFillColor;

  /// Check mark color of checkboxes.
  final Color checkboxCheckColor;

  /// Background color of the pagination bar.
  final Color paginationBackgroundColor;

  /// Background color of the selected page tab.
  final Color tabSelectedColor;

  /// Background color of an unselected page tab.
  final Color tabUnselectedColor;

  /// Border color of page tabs.
  final Color tabBorderColor;

  /// Text color of the selected page tab.
  final Color tabSelectedTextColor;

  /// Text color of an unselected page tab.
  final Color tabUnselectedTextColor;

  /// Color of the ellipsis shown between page-tab windows.
  final Color ellipsisColor;

  /// Color of enabled "previous"/"next" pagination controls.
  final Color paginationEnabledColor;

  /// Color of disabled "previous"/"next" pagination controls.
  final Color paginationDisabledColor;

  /// Base color of the shimmer placeholder bars shown while
  /// `SHTable.isLoading` is `true`.
  final Color shimmerBaseColor;

  /// Moving highlight color of the shimmer placeholder bars.
  final Color shimmerHighlightColor;

  /// Optional font family applied to headers and pagination controls.
  final String? fontFamily;

  /// Font size of header labels.
  final double headingFontSize;

  /// Corner radius applied to the table and page tabs.
  final double borderRadius;

  /// Thickness of the divider between rows.
  final double dividerThickness;

  /// Minimum height of a data row.
  final double dataRowMinHeight;

  /// Width/height of a single page tab.
  final double tabSize;

  const SHTableTheme({
    this.headingRowColor = const Color(0xFF003763),
    this.headingTextColor = Colors.white,
    this.selectedRowColor = const Color(0xFF0078D7),
    this.rowColor = Colors.white,
    this.rowColors,
    this.hoverRowColor = const Color(0xFFE8F0F7),
    this.selectedTextColor = Colors.white,
    this.rowTextColor = Colors.black,
    this.mutedTextColor = const Color(0xFF9E9E9E),
    this.checkboxFillColor = Colors.white,
    this.checkboxCheckColor = Colors.black,
    this.paginationBackgroundColor = const Color(0xFFF2F4F6),
    this.tabSelectedColor = Colors.white,
    this.tabUnselectedColor = const Color(0xFF003763),
    this.tabBorderColor = const Color(0xFF003763),
    this.tabSelectedTextColor = Colors.black,
    this.tabUnselectedTextColor = Colors.white,
    this.ellipsisColor = Colors.grey,
    this.paginationEnabledColor = const Color(0xFF003763),
    this.paginationDisabledColor = const Color(0xFF575B61),
    this.shimmerBaseColor = const Color(0xFFE0E0E0),
    this.shimmerHighlightColor = const Color(0xFFF5F5F5),
    this.fontFamily,
    this.headingFontSize = 16,
    this.borderRadius = 8,
    this.dividerThickness = 1.5,
    this.dataRowMinHeight = 40,
    this.tabSize = 48,
  });

  /// The default light theme. Identical to the default constructor.
  static const SHTableTheme light = SHTableTheme();

  /// A dark-friendly preset.
  static const SHTableTheme dark = SHTableTheme(
    headingRowColor: Color(0xFF1E1E1E),
    headingTextColor: Colors.white,
    selectedRowColor: Color(0xFF0A84FF),
    rowColor: Color(0xFF2A2A2A),
    hoverRowColor: Color(0xFF3A3A3A),
    selectedTextColor: Colors.white,
    rowTextColor: Colors.white,
    checkboxFillColor: Color(0xFF2A2A2A),
    checkboxCheckColor: Colors.white,
    paginationBackgroundColor: Color(0xFF1E1E1E),
    tabSelectedColor: Colors.white,
    tabUnselectedColor: Color(0xFF2A2A2A),
    tabBorderColor: Color(0xFF3A3A3A),
    tabSelectedTextColor: Colors.black,
    tabUnselectedTextColor: Colors.white,
    paginationEnabledColor: Colors.white,
    paginationDisabledColor: Color(0xFF6B6B6B),
    shimmerBaseColor: Color(0xFF3A3A3A),
    shimmerHighlightColor: Color(0xFF4A4A4A),
  );

  /// Returns a copy of this theme with the given fields replaced.
  SHTableTheme copyWith({
    Color? headingRowColor,
    Color? headingTextColor,
    Color? selectedRowColor,
    Color? rowColor,
    List<Color>? rowColors,
    Color? hoverRowColor,
    Color? selectedTextColor,
    Color? rowTextColor,
    Color? mutedTextColor,
    Color? checkboxFillColor,
    Color? checkboxCheckColor,
    Color? paginationBackgroundColor,
    Color? tabSelectedColor,
    Color? tabUnselectedColor,
    Color? tabBorderColor,
    Color? tabSelectedTextColor,
    Color? tabUnselectedTextColor,
    Color? ellipsisColor,
    Color? paginationEnabledColor,
    Color? paginationDisabledColor,
    Color? shimmerBaseColor,
    Color? shimmerHighlightColor,
    String? fontFamily,
    double? headingFontSize,
    double? borderRadius,
    double? dividerThickness,
    double? dataRowMinHeight,
    double? tabSize,
  }) {
    return SHTableTheme(
      headingRowColor: headingRowColor ?? this.headingRowColor,
      headingTextColor: headingTextColor ?? this.headingTextColor,
      selectedRowColor: selectedRowColor ?? this.selectedRowColor,
      rowColor: rowColor ?? this.rowColor,
      rowColors: rowColors ?? this.rowColors,
      hoverRowColor: hoverRowColor ?? this.hoverRowColor,
      selectedTextColor: selectedTextColor ?? this.selectedTextColor,
      rowTextColor: rowTextColor ?? this.rowTextColor,
      mutedTextColor: mutedTextColor ?? this.mutedTextColor,
      checkboxFillColor: checkboxFillColor ?? this.checkboxFillColor,
      checkboxCheckColor: checkboxCheckColor ?? this.checkboxCheckColor,
      paginationBackgroundColor:
          paginationBackgroundColor ?? this.paginationBackgroundColor,
      tabSelectedColor: tabSelectedColor ?? this.tabSelectedColor,
      tabUnselectedColor: tabUnselectedColor ?? this.tabUnselectedColor,
      tabBorderColor: tabBorderColor ?? this.tabBorderColor,
      tabSelectedTextColor: tabSelectedTextColor ?? this.tabSelectedTextColor,
      tabUnselectedTextColor:
          tabUnselectedTextColor ?? this.tabUnselectedTextColor,
      ellipsisColor: ellipsisColor ?? this.ellipsisColor,
      paginationEnabledColor:
          paginationEnabledColor ?? this.paginationEnabledColor,
      paginationDisabledColor:
          paginationDisabledColor ?? this.paginationDisabledColor,
      shimmerBaseColor: shimmerBaseColor ?? this.shimmerBaseColor,
      shimmerHighlightColor:
          shimmerHighlightColor ?? this.shimmerHighlightColor,
      fontFamily: fontFamily ?? this.fontFamily,
      headingFontSize: headingFontSize ?? this.headingFontSize,
      borderRadius: borderRadius ?? this.borderRadius,
      dividerThickness: dividerThickness ?? this.dividerThickness,
      dataRowMinHeight: dataRowMinHeight ?? this.dataRowMinHeight,
      tabSize: tabSize ?? this.tabSize,
    );
  }
}

/// Localizable strings used by the pagination bar.
@immutable
class SHTablePaginationLabels {
  /// Label for the "previous page" control.
  final String previous;

  /// Label for the "next page" control.
  final String next;

  const SHTablePaginationLabels({
    this.previous = 'Previous',
    this.next = 'Next',
  });

  /// Arabic preset matching the original design (`< السابق` / `التالي >`).
  static const SHTablePaginationLabels arabic = SHTablePaginationLabels(
    previous: '< السابق',
    next: 'التالي >',
  );
}
