import 'package:flutter/widgets.dart';

/// Describes a single column in an [SHTable].
///
/// A column maps to a key ([id]) inside each row map and controls how that
/// value is rendered (numeric alignment, price/count formatting) and how much
/// horizontal space it receives relative to other columns via [weight].
@immutable
class SHColumn {
  /// Key used to look up this column's value inside a row map.
  final String id;

  /// Human-readable header text.
  final String title;

  /// Whether the column holds numeric data (right/numeric aligned header).
  final bool isNumeric;

  /// Format the value with a thousands separator (e.g. `1234` -> `1,234`).
  final bool priceFormat;

  /// Render whole doubles without a trailing `.0` (e.g. `1.0` -> `1`).
  final bool countFormat;

  /// When `true` the column is excluded from layout and rendering.
  final bool hidden;

  /// Whether tapping this column's header sorts the table by it.
  ///
  /// Tapping the header of a sortable column sorts ascending; tapping the
  /// same header again reverses the direction. Values that parse as numbers
  /// are compared numerically, everything else case-insensitively as text.
  final bool sortable;

  /// Builds this column's cell content in place of the plain text, e.g. a
  /// status dot or an icon. [value] is the raw row value (an empty string
  /// when the row has none); [priceFormat] and [countFormat] do not apply.
  ///
  /// Searching and sorting still use the raw value. Pass a top-level or
  /// static function to keep the column `const`.
  final Widget Function(String value, Map<String, String> row)? cellBuilder;

  /// Relative width of the column. The actual pixel width is
  /// `tableWidth * weight / sumOfWeights`.
  final double weight;

  const SHColumn({
    required this.id,
    required this.title,
    required this.weight,
    this.isNumeric = false,
    this.priceFormat = false,
    this.countFormat = false,
    this.hidden = false,
    this.sortable = false,
    this.cellBuilder,
  }) : assert(weight > 0, 'weight must be greater than 0');

  /// Returns a copy of this column with the given fields replaced.
  SHColumn copyWith({
    String? id,
    String? title,
    bool? isNumeric,
    bool? priceFormat,
    bool? countFormat,
    bool? hidden,
    bool? sortable,
    double? weight,
    Widget Function(String value, Map<String, String> row)? cellBuilder,
  }) {
    return SHColumn(
      id: id ?? this.id,
      title: title ?? this.title,
      isNumeric: isNumeric ?? this.isNumeric,
      priceFormat: priceFormat ?? this.priceFormat,
      countFormat: countFormat ?? this.countFormat,
      hidden: hidden ?? this.hidden,
      sortable: sortable ?? this.sortable,
      weight: weight ?? this.weight,
      cellBuilder: cellBuilder ?? this.cellBuilder,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SHColumn &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          isNumeric == other.isNumeric &&
          priceFormat == other.priceFormat &&
          countFormat == other.countFormat &&
          hidden == other.hidden &&
          sortable == other.sortable &&
          weight == other.weight &&
          cellBuilder == other.cellBuilder;

  @override
  int get hashCode => Object.hash(
        id,
        title,
        isNumeric,
        priceFormat,
        countFormat,
        hidden,
        sortable,
        weight,
        cellBuilder,
      );
}
