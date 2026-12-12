import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/sh_column.dart';
import '../sh_table_theme.dart';

/// Builds the [DataColumn] list (header row) for an [SHTable].
///
/// This is an internal helper used by `SHTable`; it is not part of the public
/// API surface you normally interact with.
@immutable
class SHTableColumnBuilder {
  final List<SHColumn> userColumns;
  final bool hasIndexCol;
  final bool hasSelectionCol;
  final bool isAllChecked;
  final String indexColumnLabel;
  final double totalWeight;
  final double tableWidth;
  final SHTableTheme theme;
  final ValueChanged<bool?> onCheckAll;

  /// Whether the selection column's header shows the select-all checkbox.
  /// When `false` (single-select tables), the column is still reserved so
  /// row checkboxes line up, but its header is left blank.
  final bool showSelectAll;

  /// Called with the column id and the proposed direction when a sortable
  /// column's header is tapped. When `null`, headers are not tappable.
  final void Function(String colId, bool ascending)? onSort;

  const SHTableColumnBuilder({
    required this.userColumns,
    required this.hasIndexCol,
    required this.hasSelectionCol,
    required this.indexColumnLabel,
    required this.isAllChecked,
    required this.totalWeight,
    required this.tableWidth,
    required this.theme,
    required this.onCheckAll,
    this.showSelectAll = true,
    this.onSort,
  });

  /// Builds the ordered column list: optional select column, optional index
  /// column, then every visible user column.
  List<DataColumn> build() {
    final columns = userColumns
        .where((col) => !col.hidden)
        .map(_dataColumn)
        .toList();

    if (hasIndexCol) columns.insert(0, _indexColumn());
    if (hasSelectionCol) columns.insert(0, _checkColumn());
    return columns;
  }

  /// Builds blank columns that take exactly the same widths as [build].
  ///
  /// Used for the scrolling body of a fixed-header table, whose own heading
  /// row is collapsed: the real header is a separate table above it.
  List<DataColumn> buildSpacers() {
    DataColumn spacer(double width, {bool numeric = false}) => DataColumn(
          numeric: numeric,
          label: SizedBox(width: width),
        );

    return [
      if (hasSelectionCol) spacer(_unitWidth),
      if (hasIndexCol) spacer(_unitWidth),
      for (final column in userColumns)
        if (!column.hidden)
          spacer(
            // A tappable header is never narrower than its sort arrow.
            column.sortable && onSort != null
                ? math.max(_columnWidth(column), _sortArrowWidth)
                : _columnWidth(column),
            numeric: column.isNumeric,
          ),
    ];
  }

  /// `DataTable`'s own arrow icon (16) plus the gap before it (2).
  static const double _sortArrowWidth = 18;

  double get _unitWidth => tableWidth * (1.0 / totalWeight);

  double _columnWidth(SHColumn column) =>
      tableWidth * (column.weight / totalWeight);

  DataColumn _checkColumn() {
    if (!showSelectAll) {
      return DataColumn(label: SizedBox(width: _unitWidth));
    }
    return DataColumn(
      label: SizedBox(
        width: _unitWidth,
        child: Align(
          alignment: Alignment.center,
          child: Checkbox(
            value: isAllChecked,
            fillColor: WidgetStateProperty.resolveWith<Color?>(
              (states) => theme.checkboxFillColor,
            ),
            checkColor: theme.checkboxCheckColor,
            onChanged: onCheckAll,
          ),
        ),
      ),
    );
  }

  DataColumn _indexColumn() {
    return DataColumn(
      label: SizedBox(
        width: _unitWidth,
        child: Text(
          indexColumnLabel,
          textAlign: TextAlign.center,
          style: _headerStyle,
        ),
      ),
    );
  }

  DataColumn _dataColumn(SHColumn column) {
    final width = _columnWidth(column);
    final sortCallback = onSort;
    // DataTable draws the sort arrow beside the label, so a sortable label
    // gives up that room; otherwise every sortable column widens the table.
    final labelWidth =
        column.sortable ? (width - _sortArrowWidth).clamp(0.0, width) : width;
    // Without a callback DataTable draws no arrow, so its room is kept blank
    // on the same side; the header then keeps its width and text position.
    final blankArrow = sortCallback == null ? width - labelWidth : 0.0;
    return DataColumn(
      numeric: column.isNumeric,
      onSort: column.sortable && sortCallback != null
          ? (columnIndex, ascending) => sortCallback(column.id, ascending)
          : null,
      label: Padding(
        padding: column.isNumeric
            ? EdgeInsets.only(left: blankArrow)
            : EdgeInsetsDirectional.only(end: blankArrow),
        child: SizedBox(
          width: labelWidth,
          child: Text(
            column.title,
            textAlign: TextAlign.center,
            style: _headerStyle,
          ),
        ),
      ),
    );
  }

  TextStyle get _headerStyle => TextStyle(
        fontFamily: theme.fontFamily,
        fontWeight: FontWeight.bold,
        fontSize: theme.headingFontSize,
        color: theme.headingTextColor,
      );
}
