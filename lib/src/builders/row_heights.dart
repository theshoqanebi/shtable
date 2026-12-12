import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../models/sh_column.dart';
import 'cell_value_format.dart';

/// Everything besides the row data that decides how tall a row is.
@immutable
class RowMetrics {
  final List<SHColumn> columns;
  final double tableWidth;
  final double totalWeight;
  final bool hasIndex;

  /// Height of a row whose content is no taller than one line.
  final double minHeight;

  /// Height of a blank padding row (`{}`), which has no checkbox.
  final double blankHeight;

  final TextStyle textStyle;
  final TextScaler textScaler;

  /// Whether cells are [SelectableText], which wraps slightly earlier than
  /// [Text] and forces every line to the same height.
  final bool selectableText;

  /// Whether the caller builds some of the content, so that its height is
  /// known only after layout.
  final bool hasCustomContent;

  const RowMetrics({
    required this.columns,
    required this.tableWidth,
    required this.totalWeight,
    required this.hasIndex,
    required this.minHeight,
    required this.blankHeight,
    required this.textStyle,
    required this.textScaler,
    required this.selectableText,
    required this.hasCustomContent,
  });

  bool _sameAs(RowMetrics other) =>
      tableWidth == other.tableWidth &&
      totalWeight == other.totalWeight &&
      hasIndex == other.hasIndex &&
      minHeight == other.minHeight &&
      blankHeight == other.blankHeight &&
      textStyle == other.textStyle &&
      textScaler == other.textScaler &&
      selectableText == other.selectableText &&
      hasCustomContent == other.hasCustomContent &&
      columns.length == other.columns.length &&
      Iterable<int>.generate(columns.length)
          .every((i) => _sameColumn(columns[i], other.columns[i]));

  // Compares whether there is a cellBuilder, not which one: an inline closure
  // differs on every build, and measuring corrects the height anyway.
  static bool _sameColumn(SHColumn a, SHColumn b) =>
      identical(a, b) ||
      a.id == b.id &&
          a.weight == b.weight &&
          a.hidden == b.hidden &&
          a.priceFormat == b.priceFormat &&
          a.countFormat == b.countFormat &&
          (a.cellBuilder == null) == (b.cellBuilder == null);
}

class _RowHeight {
  final double text;
  double? measured;

  _RowHeight(this.text);
}

/// Knows the height of every row without building it, so the list can jump
/// straight to any offset.
///
/// Text heights are computed. Caller-built content cannot be, so those rows
/// start from the typical height of the first ones laid out, and take their
/// real height from [record] once they are on screen.
class RowHeights {
  RowMetrics? _metrics;
  List<Map<String, String>> _rows = const [];
  List<_RowHeight> _heights = const [];
  double? _typicalCustomHeight;

  final Map<int, double> _charWidths = {};
  final Map<int, double> _indexHeights = {};
  double _lineHeight = 0;

  /// Recomputes heights for [rows], reusing those of unchanged rows.
  ///
  /// With [keepMetrics], a change in [metrics] is put off until a later call
  /// without it. Rows on screen still get their real height from [record].
  void update(
    List<Map<String, String>> rows,
    RowMetrics metrics, {
    bool keepMetrics = false,
  }) {
    final old = _metrics;
    if (keepMetrics && old != null) metrics = old;
    if (old == null || !old._sameAs(metrics)) {
      _rows = const [];
      _heights = const [];
      _typicalCustomHeight = null;
      _charWidths.clear();
      _indexHeights.clear();
      _metrics = metrics;
      _lineHeight = _layoutText('0', double.infinity).height;
    }
    _metrics = metrics;

    // Filled only when a row is not where it was, after a search or sort.
    Map<Map<String, String>, _RowHeight>? moved;
    final heights = List<_RowHeight>.generate(rows.length, (i) {
      final row = rows[i];
      if (i < _rows.length &&
          (identical(_rows[i], row) || mapEquals(_rows[i], row))) {
        return _heights[i];
      }
      if (moved == null) {
        moved = Map.identity();
        for (var j = 0; j < _rows.length; j++) {
          moved![_rows[j]] = _heights[j];
        }
      }
      return moved![row] ?? _RowHeight(_textHeight(row));
    });
    _rows = rows;
    _heights = heights;
    _total = null;
  }

  double? _total;

  /// Height of all rows together.
  double get total {
    var sum = _total;
    if (sum == null) {
      sum = 0;
      for (var i = 0; i < _rows.length; i++) {
        sum = sum! + this[i];
      }
      _total = sum;
    }
    return sum!;
  }

  double operator [](int index) {
    final metrics = _metrics!;
    final height = _heights[index];
    if (_rows[index].isEmpty) return height.measured ?? metrics.blankHeight;
    final known = height.measured ??
        math.max(height.text, _typicalCustomHeight ?? 0);
    return metrics.hasIndex ? math.max(known, _indexHeight(index)) : known;
  }

  /// Stores heights measured during layout, by row index. Returns whether any
  /// row's height changed.
  bool record(Map<int, double> measured) {
    final before = {
      for (final index in measured.keys)
        if (index < _heights.length) index: this[index],
    };
    if (_metrics!.hasCustomContent &&
        _typicalCustomHeight == null &&
        measured.isNotEmpty) {
      final sorted = measured.values.toList()..sort();
      _typicalCustomHeight = sorted[sorted.length ~/ 2];
    }
    _total = null;
    var changed = false;
    before.forEach((index, height) {
      _heights[index].measured = measured[index];
      if ((this[index] - height).abs() > _tolerance) changed = true;
    });
    return changed;
  }

  static const double _tolerance = 0.01;

  double _textHeight(Map<String, String> row) {
    final metrics = _metrics!;
    var height = metrics.minHeight;
    for (final column in metrics.columns) {
      if (column.hidden || column.cellBuilder != null) continue;
      final text = formatCellValue(column, row[column.id]);
      if (text == null || text.isEmpty) continue;
      final width = metrics.tableWidth * (column.weight / metrics.totalWeight);
      height = math.max(height, _cellHeight(text, width));
    }
    return height;
  }

  /// The index column's numbers get narrower room than most text, so they can
  /// wrap too. Only the number of digits matters.
  double _indexHeight(int index) {
    final metrics = _metrics!;
    final digits = '${index + 1}'.length;
    return _indexHeights[digits] ??= math.max(
      0,
      _cellHeight('0' * digits, metrics.tableWidth / metrics.totalWeight),
    );
  }

  double _cellHeight(String text, double cellWidth) {
    // SelectableText keeps 3 pixels free for its cursor.
    final width = _metrics!.selectableText
        ? math.max(0.0, cellWidth - 3)
        : cellWidth;
    if (_surelyOneLine(text, width)) return _lineHeight;
    return _layoutText(text, width).height;
  }

  /// A cheap check that spares most cells a full text layout.
  bool _surelyOneLine(String text, double width) {
    var total = 0.0;
    for (final char in text.runes) {
      if (char == 0x0A || char == 0x0D || char == 0x2028 || char == 0x2029) {
        return false;
      }
      total += _charWidths[char] ??=
          _layoutText(String.fromCharCode(char), double.infinity).width;
      // Joined or kerned text can differ a little from the sum of its parts.
      if (total * 1.1 > width) return false;
    }
    return true;
  }

  Size _layoutText(String text, double maxWidth) {
    final metrics = _metrics!;
    final painter = TextPainter(
      text: TextSpan(text: text, style: metrics.textStyle),
      textDirection: TextDirection.ltr,
      textScaler: metrics.textScaler,
      strutStyle: metrics.selectableText
          ? StrutStyle.fromTextStyle(metrics.textStyle, forceStrutHeight: true)
          : null,
    )..layout(maxWidth: maxWidth);
    final size = painter.size;
    painter.dispose();
    return size;
  }
}

/// Builds list children and gives the list its exact length, which Flutter
/// would otherwise guess from the children on screen.
class KnownLengthDelegate extends SliverChildBuilderDelegate {
  final double length;

  const KnownLengthDelegate(
    super.builder, {
    required super.childCount,
    required this.length,
  });

  @override
  double? estimateMaxScrollOffset(
    int firstIndex,
    int lastIndex,
    double leadingScrollOffset,
    double trailingScrollOffset,
  ) =>
      length;
}

/// Reports the height [child] wants, whatever height the parent imposes.
class NaturalHeightReporter extends SingleChildRenderObjectWidget {
  final ValueChanged<double> onHeight;

  const NaturalHeightReporter({
    super.key,
    required this.onHeight,
    required Widget super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderNaturalHeightReporter(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) {
    (renderObject as _RenderNaturalHeightReporter).onHeight = onHeight;
  }
}

class _RenderNaturalHeightReporter extends RenderProxyBox {
  ValueChanged<double> onHeight;

  _RenderNaturalHeightReporter(this.onHeight);

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(
      BoxConstraints(
        minWidth: constraints.minWidth,
        maxWidth: constraints.maxWidth,
      ),
      parentUsesSize: true,
    );
    size = constraints.constrain(child.size);
    onHeight(child.size.height);
  }
}
