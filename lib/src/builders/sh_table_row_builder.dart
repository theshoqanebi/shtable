import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/sh_column.dart';
import '../sh_table_theme.dart';

/// Builds the [DataRow] list for an [SHTable], including the optional leading
/// checkbox cell, the optional index cell and one cell per visible column.
///
/// This is an internal helper used by `SHTable`. Empty row maps (`{}`) render
/// as blank padding rows, which `SHTable` uses to keep a fixed page height.
@immutable
class SHTableRowBuilder {
  final int startIndex;
  final List<SHColumn> columns;
  final List<Map<String, String>> rows;
  final double tableWidth;
  final double totalWeight;
  final List<bool> checkedList;
  final bool hasIndexCol;
  final bool hasSelectionCol;
  final SHTableTheme theme;
  final void Function(bool?, int) onItemCheck;

  /// Called with the global row index and the row map when a data row is
  /// tapped. When `null`, rows are not tappable and never hover-highlight.
  final void Function(int globalIndex, Map<String, String> row)? onRowTap;

  /// Whether a row is rendered faded. See `SHTable.isRowMuted`.
  final bool Function(Map<String, String> row)? isRowMuted;

  /// A marker drawn beside a row's checkbox. See
  /// `SHTable.rowIndicatorBuilder`.
  final Widget? Function(Map<String, String> row)? rowIndicatorBuilder;

  SHTableRowBuilder({
    required this.startIndex,
    required this.columns,
    required this.rows,
    required this.tableWidth,
    required this.totalWeight,
    required this.checkedList,
    required this.hasIndexCol,
    required this.hasSelectionCol,
    required this.theme,
    required this.onItemCheck,
    this.onRowTap,
    this.isRowMuted,
    this.rowIndicatorBuilder,
  });

  static final NumberFormat _priceFormat = NumberFormat('#,##0', 'en_US');

  /// Builds one [DataRow] per row map.
  List<DataRow> build() {
    return rows
        .asMap()
        .entries
        .map((entry) => _row(entry.key, entry.value))
        .toList();
  }

  double get _unitWidth => tableWidth * (1.0 / totalWeight);

  DataRow _row(int index, Map<String, String> rowData) {
    if (rowData.isEmpty) return _emptyRow(startIndex + index);

    final isChecked = index < checkedList.length && checkedList[index];
    final muted = isRowMuted?.call(rowData) ?? false;
    final cells = <DataCell>[];
    if (hasSelectionCol) {
      cells.add(
        _checkBoxCell(index, isChecked, rowIndicatorBuilder?.call(rowData)),
      );
    }
    if (hasIndexCol) cells.add(_indexCell(index, isChecked));

    for (final col in columns) {
      if (col.hidden) continue;
      final width = tableWidth * (col.weight / totalWeight);
      final builder = col.cellBuilder;
      if (builder != null) {
        final content = Center(child: builder(rowData[col.id] ?? '', rowData));
        cells.add(
          DataCell(
            SizedBox(
              width: width,
              child: muted ? Opacity(opacity: 0.5, child: content) : content,
            ),
          ),
        );
        continue;
      }
      cells.add(
        _cell(
          text: _formatValue(col, rowData[col.id]),
          color: isChecked
              ? theme.selectedTextColor
              : muted
                  ? theme.mutedTextColor
                  : theme.rowTextColor,
          width: width,
        ),
      );
    }

    final tap = onRowTap;
    final globalIndex = startIndex + index;
    return DataRow(
      onSelectChanged: tap == null ? null : (_) => tap(globalIndex, rowData),
      cells: cells,
      color: WidgetStateProperty.resolveWith<Color?>(
        (states) => _rowColor(
          globalIndex,
          isChecked,
          hovered: states.contains(WidgetState.hovered),
        ),
      ),
    );
  }

  /// The background color for the row at [globalIndex] (0-based, across the
  /// full filtered row set). Selected rows always use
  /// [SHTableTheme.selectedRowColor], regardless of [SHTableTheme.rowColors]
  /// or hover; unselected rows show [SHTableTheme.hoverRowColor] while
  /// [hovered].
  Color _rowColor(int globalIndex, bool isChecked, {bool hovered = false}) {
    if (isChecked) return theme.selectedRowColor;
    if (hovered) return theme.hoverRowColor;
    final colors = theme.rowColors;
    if (colors != null && colors.isNotEmpty) {
      return colors[globalIndex % colors.length];
    }
    return theme.rowColor;
  }

  String? _formatValue(SHColumn col, String? raw) {
    if (raw == null) return null;
    if (col.priceFormat) {
      return _priceFormat.format(num.tryParse(raw) ?? 0);
    }
    if (col.countFormat) {
      final value = double.tryParse(raw) ?? 0;
      return value == value.truncateToDouble()
          ? value.toInt().toString() // 1.0 -> '1'
          : value.toString(); // 1.5 -> '1.5'
    }
    return raw;
  }

  DataRow _emptyRow(int globalIndex) {
    final cells = <DataCell>[];
    if (hasSelectionCol) cells.add(_emptyCell());
    if (hasIndexCol) cells.add(_emptyCell());
    for (final col in columns) {
      if (!col.hidden) cells.add(_emptyCell());
    }
    return DataRow(
      cells: cells,
      color: WidgetStateProperty.resolveWith<Color?>(
        (states) => _rowColor(globalIndex, false),
      ),
    );
  }

  DataCell _indexCell(int index, bool isChecked) {
    return _cell(
      text: '${startIndex + index + 1}',
      color: isChecked ? theme.selectedTextColor : theme.rowTextColor,
      width: _unitWidth,
    );
  }

  DataCell _checkBoxCell(int index, bool isChecked, Widget? indicator) {
    final checkbox = Checkbox(
      value: isChecked,
      fillColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => theme.checkboxFillColor,
      ),
      checkColor: theme.checkboxCheckColor,
      onChanged: (value) => onItemCheck(value, index),
    );
    return DataCell(
      SizedBox(
        width: _unitWidth,
        // The indicator overlays the column's leading edge, so it never
        // changes the column's width.
        child: indicator == null
            ? checkbox
            : Stack(
                alignment: Alignment.center,
                children: [
                  checkbox,
                  PositionedDirectional(start: 0, child: indicator),
                ],
              ),
      ),
    );
  }

  DataCell _cell({
    required String? text,
    required Color color,
    required double width,
  }) {
    final style = TextStyle(color: color, fontFamily: theme.fontFamily);
    return DataCell(
      SizedBox(
        width: width,
        // SelectableText competes with the row's tap detector in the gesture
        // arena and wins, so tappable rows render plain Text instead --
        // otherwise taps on cell text would never reach onRowTap.
        child: onRowTap != null
            ? Text(text ?? '', textAlign: TextAlign.center, style: style)
            : SelectableText(
                text ?? '',
                showCursor: false,
                textAlign: TextAlign.center,
                style: style,
              ),
      ),
    );
  }

  DataCell _emptyCell() {
    // No width of its own: the header decides, so a blank row can never widen
    // a column when it is laid out apart from the other rows.
    return const DataCell(SizedBox.shrink());
  }
}
