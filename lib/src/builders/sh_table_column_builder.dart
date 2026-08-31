import 'package:flutter/material.dart';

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

  double get _unitWidth => tableWidth * (1.0 / totalWeight);

  DataColumn _checkColumn() {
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
    final width = tableWidth * (column.weight / totalWeight);
    return DataColumn(
      numeric: column.isNumeric,
      label: SizedBox(
        width: width,
        child: Text(
          column.title,
          textAlign: TextAlign.center,
          style: _headerStyle,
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
