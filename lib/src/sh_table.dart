import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';

import 'builders/row_heights.dart';
import 'builders/sh_table_column_builder.dart';
import 'builders/sh_table_row_builder.dart';
import 'models/sh_column.dart';
import 'sh_table_controller.dart';
import 'sh_table_theme.dart';
import 'widgets/column_resize_handle.dart';
import 'widgets/sh_table_tabs.dart';

/// A configurable, paginated, selectable data table.
///
/// [SHTable] renders a Material [DataTable] driven by a list of [SHColumn]
/// definitions and a list of row maps (`columnId -> value`). It adds:
///
/// * an optional leading checkbox column with select-all / per-row selection,
/// * an optional 1-based index column,
/// * weighted column widths that fill the available width,
/// * optional client-side pagination with a windowed page bar, or your own
///   pagination UI via [paginationBuilder],
/// * an optional header that stays in place while the rows scroll
///   ([fixedHeader]),
/// * header-tap sorting on columns marked [SHColumn.sortable] (tap again to
///   reverse), driven by [SHTableController.sortBy],
/// * columns the user can resize by dragging ([resizableColumns]),
/// * price/count value formatting per column,
/// * full theming via [SHTableTheme] and a configurable [direction],
/// * an optional [decoration] for a border, background or shadow around the
///   table,
/// * a shimmer loading state via [isLoading],
/// * custom cell widgets ([SHColumn.cellBuilder]), a marker beside the
///   checkbox ([rowIndicatorBuilder]) and faded inactive rows ([isRowMuted]),
/// * tappable rows with hover highlighting via [onRowTap],
/// * an optional single-selection mode via [singleSelect].
///
/// State (current page, search and selection) lives in an [SHTableController]
/// so it can be shared with surrounding widgets (search fields, bulk actions).
///
/// ```dart
/// SHTable(
///   controller: controller,
///   columns: const [
///     SHColumn(id: 'name', title: 'Name', weight: 3),
///     SHColumn(id: 'price', title: 'Price', weight: 2, priceFormat: true),
///   ],
///   rows: rows,
///   pagination: true,
/// )
/// ```
class SHTable extends StatefulWidget {
  /// Controller holding pagination, search and selection state.
  final SHTableController controller;

  /// Column definitions, in display order.
  final List<SHColumn> columns;

  /// Row data; each map is keyed by [SHColumn.id].
  final List<Map<String, String>> rows;

  /// Whether to show the 1-based index column.
  final bool hasIndex;

  /// Whether to show the leading checkbox column and allow row selection.
  /// When `false`, no checkbox column is rendered and rows cannot be
  /// selected through the UI.
  final bool selectable;

  /// Whether only one row may be selected at a time.
  ///
  /// When `true`, checking a row automatically unchecks the previously
  /// selected row (via [SHTableController.selectOnly]) and the header
  /// select-all checkbox is hidden. Unchecking the selected row clears the
  /// selection. Has no effect when [selectable] is `false`.
  final bool singleSelect;

  /// Whether to paginate the rows and show the page bar.
  ///
  /// When `false`, every (filtered) row can be scrolled to, though only those
  /// near the visible area are built, and [maxPageItems] is
  /// ignored; [SHTableController.totalPages] stays at 1.
  final bool pagination;

  /// Whether the header row stays visible while the rows scroll under it.
  ///
  /// Applies only when [pagination] is `false`; ignored otherwise. Set it to
  /// `false` to let the header scroll away with the rows.
  ///
  /// The table needs a bounded height to scroll within, which it has by
  /// default (see [expanded]). With `expanded: false`, give it one yourself
  /// (for example with a [SizedBox]). In an unbounded parent, such as another
  /// scroll view, the header scrolls away with the rows and every row is
  /// built up front.
  final bool fixedHeader;

  /// When paginating, pad the last page with blank rows so every page has the
  /// same height. Ignored when [pagination] is `false`.
  final bool fillEmpty;

  /// Header label for the index column.
  final String indexLabel;

  /// Maximum number of rows shown per page. Ignored when [pagination] is
  /// `false` (all rows are rendered).
  final int maxPageItems;

  /// Horizontal gap between columns (passed to [DataTable.columnSpacing]).
  final double columnSpacing;

  /// Outer horizontal margin (passed to [DataTable.horizontalMargin]).
  final double horizontalMargin;

  /// Visual theme. Defaults to [SHTableTheme.light].
  final SHTableTheme theme;

  /// Optional decoration (border, background color, gradient, box shadow,
  /// ...) painted around the table.
  ///
  /// Wraps just the table area, not the pagination footer. Any border width
  /// in [decoration] is automatically accounted for when sizing columns, so
  /// the table never overflows:
  ///
  /// ```dart
  /// SHTable(
  ///   controller: controller,
  ///   columns: columns,
  ///   rows: rows,
  ///   decoration: BoxDecoration(
  ///     border: Border.all(color: Colors.grey.shade300),
  ///     borderRadius: BorderRadius.circular(8),
  ///   ),
  /// )
  /// ```
  ///
  /// For rounded corners to line up with [SHTableTheme.borderRadius] (which
  /// clips the heading/row backgrounds), give [decoration] a matching
  /// [BoxDecoration.borderRadius].
  final BoxDecoration? decoration;

  /// Layout direction of the table and pagination bar.
  final TextDirection direction;

  /// Localized labels for the pagination controls.
  final SHTablePaginationLabels paginationLabels;

  /// Number of page tabs visible in the pagination window.
  final int paginationWindowSize;

  /// Build your own pagination UI instead of the built-in page bar.
  ///
  /// When set, this replaces [SHTableTabs] in the footer -- [theme],
  /// [paginationLabels] and [paginationWindowSize] are then ignored. Rows are
  /// still paginated by [controller] and [maxPageItems] exactly as with the
  /// built-in bar; drive your UI with [controller] directly (it's the same
  /// instance you passed to [SHTable], so just close over it):
  ///
  /// ```dart
  /// SHTable(
  ///   controller: controller,
  ///   columns: columns,
  ///   rows: rows,
  ///   pagination: true,
  ///   paginationBuilder: (context) => Row(
  ///     mainAxisAlignment: MainAxisAlignment.center,
  ///     children: [
  ///       IconButton(
  ///         icon: const Icon(Icons.chevron_left),
  ///         onPressed: controller.hasPreviousPage
  ///             ? controller.previousPage
  ///             : null,
  ///       ),
  ///       Text('${controller.currentPage} / ${controller.totalPages}'),
  ///       IconButton(
  ///         icon: const Icon(Icons.chevron_right),
  ///         onPressed: controller.hasNextPage ? controller.nextPage : null,
  ///       ),
  ///     ],
  ///   ),
  /// )
  /// ```
  ///
  /// [SHTable] already listens to [controller] and rebuilds (and so calls
  /// this builder again) whenever it changes, so there's no need to wrap it
  /// in your own listener. [pagination] still controls whether the footer
  /// (built-in or custom) renders at all.
  final WidgetBuilder? paginationBuilder;

  /// Called when a data row is tapped, with the row's global index (0-based,
  /// across the full filtered row set -- the same indexing used by
  /// selection) and the row map itself.
  ///
  /// When set, rows become tappable and highlight with
  /// [SHTableTheme.hoverRowColor] while the pointer hovers over them
  /// (selected rows keep [SHTableTheme.selectedRowColor]). Tapping a row
  /// does not change the selection -- checkboxes remain the only selection
  /// UI.
  ///
  /// While set, cell text renders as plain (non-selectable) [Text] instead
  /// of [SelectableText], so taps reach the row rather than the
  /// text-selection gesture handler.
  ///
  /// ```dart
  /// SHTable(
  ///   controller: controller,
  ///   columns: columns,
  ///   rows: rows,
  ///   onRowTap: (index, row) => openDetails(row),
  /// )
  /// ```
  final void Function(int index, Map<String, String> row)? onRowTap;

  /// Returns `true` for rows that should look inactive: their text takes
  /// [SHTableTheme.mutedTextColor] and custom cells are faded. Muted rows can
  /// still be selected and tapped.
  ///
  /// ```dart
  /// SHTable(
  ///   controller: controller,
  ///   columns: columns,
  ///   rows: rows,
  ///   isRowMuted: (row) => row['status'] == 'inactive',
  /// )
  /// ```
  final bool Function(Map<String, String> row)? isRowMuted;

  /// Builds a small marker beside a row's checkbox -- a status dot, an icon.
  /// Return `null` for rows that need none. Keep it narrow (about 12 logical
  /// pixels). Shown only when [selectable] is `true`.
  ///
  /// Use this for state that applies to the whole row, and
  /// [SHColumn.cellBuilder] for state that belongs in its own column; a table
  /// can use both.
  ///
  /// ```dart
  /// SHTable(
  ///   controller: controller,
  ///   columns: columns,
  ///   rows: rows,
  ///   rowIndicatorBuilder: (row) => row['status'] == 'active'
  ///       ? const Icon(Icons.circle, size: 10, color: Colors.green)
  ///       : const Icon(Icons.pause_circle_outline, size: 12),
  /// )
  /// ```
  final Widget? Function(Map<String, String> row)? rowIndicatorBuilder;

  /// Whether the table is in a loading state.
  ///
  /// While `true`, data rows are replaced with shimmering placeholder bars
  /// ([shimmerRowCount] rows of them) and the pagination footer is hidden;
  /// the header row stays visible. Shimmer colors come from
  /// [SHTableTheme.shimmerBaseColor] and [SHTableTheme.shimmerHighlightColor].
  ///
  /// ```dart
  /// SHTable(
  ///   controller: controller,
  ///   columns: columns,
  ///   rows: rows, // typically still empty while loading
  ///   isLoading: _isFetching,
  /// )
  /// ```
  final bool isLoading;

  /// Number of shimmer placeholder rows shown while [isLoading] is `true`.
  /// Defaults to [maxPageItems].
  final int? shimmerRowCount;

  /// Whether the user can resize columns by dragging the divider between two
  /// column headers.
  ///
  /// Dragging widens one column and narrows its neighbour, so the table always
  /// fills its width. The checkbox and index columns keep their size.
  ///
  /// The sizes live in [SHTableController.columnWeights]. Save that map and
  /// pass it to [SHTableController.setColumnWeights] to restore them, or call
  /// [SHTableController.resetColumnWeights] to undo all resizing.
  final bool resizableColumns;

  /// Controls the table's vertical scrolling.
  ///
  /// Use it to attach a [Scrollbar], or to restore an earlier position with
  /// [ScrollController.initialScrollOffset]. The caller owns and disposes it.
  /// It has no effect when the table sits in a parent with unbounded height,
  /// where the parent does the scrolling.
  ///
  /// ```dart
  /// Expanded(
  ///   child: Scrollbar(
  ///     controller: scrollController,
  ///     child: SHTable(
  ///       controller: controller,
  ///       columns: columns,
  ///       rows: rows,
  ///       scrollController: scrollController,
  ///       expanded: false,
  ///     ),
  ///   ),
  /// )
  /// ```
  final ScrollController? scrollController;

  /// Blank space after the last row (or after the page bar when paginating),
  /// inside the scrolling area, so that floating buttons over the table do
  /// not cover its end.
  final double bottomPadding;

  /// Whether to wrap the table in an [Expanded]. Set to `false` when not
  /// placing the table directly inside a [Column]/[Row]/[Flex].
  final bool expanded;

  const SHTable({
    super.key,
    required this.controller,
    required this.columns,
    required this.rows,
    this.hasIndex = true,
    this.selectable = true,
    this.singleSelect = false,
    this.pagination = false,
    this.fixedHeader = true,
    this.fillEmpty = true,
    this.indexLabel = '#',
    this.maxPageItems = 10,
    this.columnSpacing = 12,
    this.horizontalMargin = 12,
    this.theme = SHTableTheme.light,
    this.decoration,
    this.direction = TextDirection.ltr,
    this.paginationLabels = const SHTablePaginationLabels(),
    this.paginationWindowSize = 5,
    this.paginationBuilder,
    this.onRowTap,
    this.isRowMuted,
    this.rowIndicatorBuilder,
    this.isLoading = false,
    this.shimmerRowCount,
    this.resizableColumns = false,
    this.scrollController,
    this.bottomPadding = 0,
    this.expanded = true,
  })  : assert(maxPageItems > 0, 'maxPageItems must be greater than 0'),
        assert(bottomPadding >= 0, 'bottomPadding must not be negative'),
        assert(
          shimmerRowCount == null || shimmerRowCount > 0,
          'shimmerRowCount must be greater than 0',
        );

  @override
  State<SHTable> createState() => _SHTableState();
}

class _SHTableState extends State<SHTable> {
  bool _checkAll = false;
  List<bool> _checkStatus = [];
  double _totalWeight = 1;
  final RowHeights _rowHeights = RowHeights();
  final Map<int, double> _measuredHeights = {};

  /// [SHTable.columns] with the user's column sizes applied.
  List<SHColumn> _columns = const [];

  /// The weights of the two columns being resized, as the drag began.
  (SHColumn, SHColumn)? _resizing;

  /// Columns cannot be dragged narrower than this.
  static const double _minColumnWidth = 48;

  SHTableController get _controller => widget.controller;
  int get _currentPage => _controller.currentPage;
  int get _lastPage => _controller.totalPages;

  List<Map<String, String>> get _filteredRows =>
      _controller.applySort(_controller.applySearch(widget.rows));

  /// Index of the sorted column within the built [DataTable] columns
  /// (checkbox and index columns included), or `null` when unsorted or the
  /// sorted column is hidden/gone.
  int? get _sortColumnIndex {
    if (!_controller.hasSort) return null;
    final visible = _columns.where((c) => !c.hidden).toList();
    final index = visible.indexWhere((c) => c.id == _controller.sortColumnId);
    if (index == -1) return null;
    var offset = 0;
    if (widget.selectable) offset += 1;
    if (widget.hasIndex) offset += 1;
    return offset + index;
  }

  int get _pageStart =>
      widget.pagination ? (_currentPage - 1) * widget.maxPageItems : 0;

  List<Map<String, String>> get _visibleRows {
    final filtered = _filteredRows;
    if (!widget.pagination) return [...filtered];
    final start = _pageStart.clamp(0, filtered.length);
    final end = (start + widget.maxPageItems).clamp(0, filtered.length);
    final pageRows = filtered.sublist(start, end);
    if (widget.fillEmpty) {
      final padding = widget.maxPageItems - pageRows.length;
      return [
        ...pageRows,
        ...List.generate(padding, (_) => <String, String>{})
      ];
    }
    return [...pageRows];
  }

  List<bool> get _visibleChecks {
    if (!widget.pagination) return List.of(_checkStatus);
    final start = _pageStart.clamp(0, _checkStatus.length);
    final end = (start + widget.maxPageItems).clamp(0, _checkStatus.length);
    return _checkStatus.sublist(start, end);
  }

  @override
  void initState() {
    super.initState();
    _resetChecks();
    _updateTotalPages();
    _controller.addListener(_onControllerUpdate);
  }

  @override
  void didUpdateWidget(SHTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerUpdate);
      widget.controller.addListener(_onControllerUpdate);
    }
    if (oldWidget.rows.length != widget.rows.length) {
      _resetChecks();
      _updateTotalPages();
    } else if (oldWidget.pagination != widget.pagination ||
        oldWidget.maxPageItems != widget.maxPageItems) {
      _updateTotalPages();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerUpdate);
    super.dispose();
  }

  void _onControllerUpdate() {
    if (!_controller.hasSelection) {
      _resetChecks();
    }
    _updateTotalPages();
    if (mounted) setState(() {});
  }

  void _resetChecks() {
    _checkStatus = List<bool>.filled(widget.rows.length, false);
    _checkAll = false;
  }

  void _updateTotalPages() {
    if (!widget.pagination) {
      // All rows are shown on a single "page"; this also clamps any stale
      // currentPage back to 1.
      _controller.setTotalPages(1);
      return;
    }
    final total = (_filteredRows.length / widget.maxPageItems).ceil();
    _controller.setTotalPages(total < 1 ? 1 : total);
  }

  void _applyColumnWeights() {
    final weights = _controller.columnWeights;
    _columns = weights.isEmpty
        ? widget.columns
        : [
            for (final column in widget.columns)
              column.copyWith(weight: weights[column.id]),
          ];
  }

  void _computeTotalWeight() {
    var sum = 0.0;
    if (widget.selectable) sum += 1; // checkbox column
    if (widget.hasIndex) sum += 1;
    for (final column in _columns) {
      if (!column.hidden) sum += column.weight;
    }
    _totalWeight = sum == 0 ? 1 : sum;
  }

  int get _visibleColumnCount {
    var count = 0;
    if (widget.selectable) count += 1; // checkbox column
    if (widget.hasIndex) count += 1;
    count += _columns.where((c) => !c.hidden).length;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    _applyColumnWeights();
    _computeTotalWeight();

    final content = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: widget.pagination
          ? SingleChildScrollView(
              controller: widget.scrollController,
              padding: EdgeInsets.only(bottom: widget.bottomPadding),
              child: Column(
                children: [
                  _buildTableArea(
                    (context, width, _) => _withResizeHandles(
                      context,
                      width,
                      _buildTable(
                        columns: _columnBuilder(width).build(),
                        rows: _buildRows(width),
                      ),
                    ),
                  ),
                  if (!widget.isLoading)
                    widget.paginationBuilder?.call(context) ??
                        _buildPaginationBar(),
                ],
              ),
            )
          // Loosens the height, so a short table (and its decoration) still
          // ends at its last row instead of stretching to fill the parent.
          : Align(
              alignment: Alignment.topCenter,
              heightFactor: 1,
              child: _buildTableArea(_buildScrollingTable),
            ),
    );

    return widget.expanded ? Expanded(child: content) : content;
  }

  /// The decorated table area. [builder] gets the width left for columns and
  /// whether the height is bounded.
  Widget _buildTableArea(
    Widget Function(
      BuildContext context,
      double usableWidth,
      bool boundedHeight,
    ) builder,
  ) {
    return Container(
      decoration: widget.decoration,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final usableWidth = constraints.maxWidth -
              (widget.horizontalMargin * 2) -
              (widget.columnSpacing * (_visibleColumnCount - 1));
          return ClipRRect(
            borderRadius: BorderRadius.circular(widget.theme.borderRadius - 1),
            child: Directionality(
              textDirection: widget.direction,
              child: builder(
                context,
                usableWidth < 0 ? 0 : usableWidth,
                constraints.hasBoundedHeight,
              ),
            ),
          );
        },
      ),
    );
  }

  /// The table without pagination: a header above a lazy list in which each
  /// row is its own one-row [DataTable], so only rows near the visible area
  /// are built. Column widths do not depend on cell content, which keeps the
  /// separate tables aligned.
  Widget _buildScrollingTable(
    BuildContext context,
    double usableWidth,
    bool boundedHeight,
  ) {
    final columnBuilder = _columnBuilder(usableWidth);
    final padding = EdgeInsets.only(bottom: widget.bottomPadding);

    if (!boundedHeight) {
      // The parent does the scrolling, so there is no visible area to build
      // rows for: draw them all in one table.
      return Padding(
        padding: padding,
        child: _withResizeHandles(
          context,
          usableWidth,
          _buildTable(
            columns: columnBuilder.build(),
            rows: _buildRows(usableWidth),
          ),
        ),
      );
    }

    final header = _withResizeHandles(
      context,
      usableWidth,
      _buildTable(columns: columnBuilder.build()),
    );
    final spacers = columnBuilder.buildSpacers();
    final shimmerRows =
        widget.isLoading ? _buildShimmerRows(usableWidth) : null;
    final rows =
        shimmerRows == null ? _visibleRows : const <Map<String, String>>[];
    _rowHeights.update(
      rows,
      _rowMetrics(context, usableWidth),
      // Working out every row again on each drag movement would stutter in a
      // long table, so rows off screen wait until the drag ends.
      keepMetrics: _resizing != null,
    );
    final shimmerHeight = math.max(widget.theme.dataRowMinHeight, 14.0);
    final headerHeight = _headerHeight(context);
    final leading = widget.fixedHeader ? 0 : 1;

    final list = ListView.custom(
      controller: widget.scrollController,
      // Hugs short content; with a bounded height it still builds lazily.
      shrinkWrap: true,
      // ListView's default physics would let even a short table be dragged.
      physics: const ScrollPhysics(),
      padding: padding,
      // With every height known, a long jump goes straight to its target
      // instead of laying out all the rows on the way.
      itemExtentBuilder: (item, _) {
        if (item < leading) return headerHeight;
        final index = item - leading;
        if (shimmerRows != null) {
          return index < shimmerRows.length ? shimmerHeight : null;
        }
        return index < rows.length ? _rowHeights[index] : null;
      },
      childrenDelegate: KnownLengthDelegate(
        (context, item) {
          if (item < leading) return header;
          final index = item - leading;
          final row = _buildTable(
            columns: spacers,
            showHeader: false,
            rows: [
              shimmerRows?[index] ??
                  _rowBuilder(
                    usableWidth,
                    startIndex: index,
                    rows: [rows[index]],
                    checks: [index < _checkStatus.length && _checkStatus[index]],
                  ).build().single,
            ],
          );
          if (shimmerRows != null) return row;
          return NaturalHeightReporter(
            onHeight: (height) => _onRowMeasured(index, height),
            child: row,
          );
        },
        childCount: leading + (shimmerRows?.length ?? rows.length),
        length: leading * headerHeight +
            (shimmerRows == null
                ? _rowHeights.total
                : shimmerRows.length * shimmerHeight),
      ),
    );
    if (!widget.fixedHeader) return list;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [header, Flexible(child: list)],
    );
  }

  double _headerHeight(BuildContext context) =>
      DataTableTheme.of(context).headingRowHeight ??
      Theme.of(context).dataTableTheme.headingRowHeight ??
      56.0; // DataTable's default

  /// Lays the draggable dividers over the header row at the top of [table].
  Widget _withResizeHandles(
    BuildContext context,
    double usableWidth,
    Widget table,
  ) {
    if (!widget.resizableColumns) return table;

    final columns = _columns.where((c) => !c.hidden).toList();
    final unitWidth = usableWidth / _totalWeight;
    final handles = <Widget>[];
    // Middle of the gap before the first user column.
    var divider = widget.horizontalMargin - widget.columnSpacing / 2;
    if (widget.selectable) divider += unitWidth + widget.columnSpacing;
    if (widget.hasIndex) divider += unitWidth + widget.columnSpacing;
    for (var i = 0; i < columns.length - 1; i++) {
      divider += unitWidth * columns[i].weight + widget.columnSpacing;
      handles.add(
        PositionedDirectional(
          key: ValueKey(columns[i].id),
          start: divider - ColumnResizeHandle.hitWidth / 2,
          top: 0,
          width: ColumnResizeHandle.hitWidth,
          height: _headerHeight(context),
          child: ColumnResizeHandle(
            color: widget.theme.headingTextColor,
            onStart: () => _resizing = (columns[i], columns[i + 1]),
            onUpdate: (distance) => _resizeColumns(distance, usableWidth),
            onEnd: _endResize,
          ),
        ),
      );
    }
    return Stack(fit: StackFit.passthrough, children: [table, ...handles]);
  }

  /// Moves width between the two columns being resized. [distance] counts
  /// from where the drag began, so overshooting a limit and coming back keeps
  /// the divider under the pointer.
  void _resizeColumns(double distance, double usableWidth) {
    final resizing = _resizing;
    if (resizing == null || usableWidth <= 0) return;
    final (before, after) = resizing;
    final weightPerPixel = _totalWeight / usableWidth;
    final total = before.weight + after.weight;
    final minWeight = _minColumnWidth * weightPerPixel;
    // A column that already is narrower may stay so, but not shrink further.
    final lowest = math.min(minWeight, before.weight);
    final highest = total - math.min(minWeight, after.weight);
    final weight =
        (before.weight + distance * weightPerPixel).clamp(lowest, highest);
    _controller.setColumnWeights({
      before.id: weight,
      after.id: total - weight,
    });
  }

  void _endResize() {
    _resizing = null;
    // Rebuilds to work out the heights put off during the drag. The handle can
    // also end a drag while it is being removed, when rebuilding must wait.
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      scheduler.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else if (mounted) {
      setState(() {});
    }
  }

  RowMetrics _rowMetrics(BuildContext context, double usableWidth) {
    final theme = Theme.of(context);
    final checkboxTheme = CheckboxTheme.of(context);
    final bodyStyle = theme.textTheme.bodyMedium!;
    final minHeight = widget.theme.dataRowMinHeight;

    var checkboxHeight = 0.0;
    if (widget.selectable) {
      final tapTarget =
          checkboxTheme.materialTapTargetSize ?? theme.materialTapTargetSize;
      final density = checkboxTheme.visualDensity ?? theme.visualDensity;
      checkboxHeight = kMinInteractiveDimension +
          density.baseSizeAdjustment.dy -
          (tapTarget == MaterialTapTargetSize.shrinkWrap ? 8 : 0);
    }

    // The style DataTable gives its cells, plus the theme's font.
    var style = bodyStyle
        .merge(
          DataTableTheme.of(context).dataTextStyle ??
              theme.dataTableTheme.dataTextStyle ??
              bodyStyle,
        )
        .merge(TextStyle(fontFamily: widget.theme.fontFamily));
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }

    return RowMetrics(
      columns: _columns,
      tableWidth: usableWidth,
      totalWeight: _totalWeight,
      hasIndex: widget.hasIndex,
      minHeight: math.max(minHeight, checkboxHeight),
      blankHeight: minHeight,
      textStyle: style,
      textScaler: MediaQuery.textScalerOf(context),
      selectableText: widget.onRowTap == null,
      hasCustomContent: (widget.selectable &&
              widget.rowIndicatorBuilder != null) ||
          _columns.any((c) => !c.hidden && c.cellBuilder != null),
    );
  }

  /// Runs during layout, so the correction waits for the end of the frame.
  void _onRowMeasured(int index, double height) {
    if (_measuredHeights.isEmpty) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        final measured = Map.of(_measuredHeights);
        _measuredHeights.clear();
        if (mounted && _rowHeights.record(measured)) setState(() {});
      });
    }
    _measuredHeights[index] = height;
  }

  SHTableColumnBuilder _columnBuilder(double usableWidth) {
    return SHTableColumnBuilder(
      userColumns: _columns,
      hasIndexCol: widget.hasIndex,
      hasSelectionCol: widget.selectable,
      showSelectAll: !widget.singleSelect,
      indexColumnLabel: widget.indexLabel,
      isAllChecked: _checkAll,
      totalWeight: _totalWeight,
      tableWidth: usableWidth,
      theme: widget.theme,
      onCheckAll: widget.isLoading ? (_) {} : _checkAllItems,
      onSort: widget.isLoading
          ? null
          : (colId, ascending) =>
              _controller.sortBy(colId, ascending: ascending),
    );
  }

  Widget _buildTable({
    required List<DataColumn> columns,
    List<DataRow> rows = const [],
    bool showHeader = true,
  }) {
    final theme = widget.theme;
    return DataTable(
      columnSpacing: widget.columnSpacing,
      horizontalMargin: widget.horizontalMargin,
      headingRowHeight: showHeader ? null : 0,
      dataRowMinHeight: theme.dataRowMinHeight,
      dataRowMaxHeight: double.infinity,
      dividerThickness: theme.dividerThickness,
      // Rows use onSelectChanged for taps; without this DataTable would
      // add its own leading checkbox column next to ours.
      showCheckboxColumn: false,
      sortColumnIndex: _sortColumnIndex,
      sortAscending: _controller.sortAscending,
      headingRowColor: WidgetStateProperty.resolveWith<Color?>(
        (states) => theme.headingRowColor,
      ),
      columns: columns,
      rows: rows,
    );
  }

  /// Every row of the current page, or all rows without pagination.
  List<DataRow> _buildRows(double usableWidth) {
    if (widget.isLoading) return _buildShimmerRows(usableWidth);
    return _rowBuilder(
      usableWidth,
      startIndex: _pageStart,
      rows: _visibleRows,
      checks: _visibleChecks,
    ).build();
  }

  /// [startIndex] is the global index of the first of [rows].
  SHTableRowBuilder _rowBuilder(
    double usableWidth, {
    required int startIndex,
    required List<Map<String, String>> rows,
    required List<bool> checks,
  }) {
    return SHTableRowBuilder(
      startIndex: startIndex,
      columns: _columns,
      rows: rows,
      tableWidth: usableWidth,
      totalWeight: _totalWeight,
      checkedList: checks,
      hasIndexCol: widget.hasIndex,
      hasSelectionCol: widget.selectable,
      theme: widget.theme,
      onItemCheck: (value, index) =>
          _singleItemCheck(value, startIndex + index),
      onRowTap: widget.onRowTap,
      isRowMuted: widget.isRowMuted,
      rowIndicatorBuilder: widget.rowIndicatorBuilder,
    );
  }

  /// Placeholder rows shown while [SHTable.isLoading]: one shimmering
  /// rounded bar per visible cell, striped with the same row colors as real
  /// rows so the skeleton matches the loaded table.
  List<DataRow> _buildShimmerRows(double usableWidth) {
    final theme = widget.theme;
    final unitWidth = usableWidth / _totalWeight;
    final count = widget.shimmerRowCount ?? widget.maxPageItems;

    DataCell shimmerCell(double width) {
      return DataCell(
        SizedBox(
          width: width,
          child: Shimmer.fromColors(
            baseColor: theme.shimmerBaseColor,
            highlightColor: theme.shimmerHighlightColor,
            child: Container(
              height: 14,
              margin: EdgeInsets.symmetric(horizontal: width * 0.15),
              decoration: BoxDecoration(
                color: theme.shimmerBaseColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      );
    }

    Color rowColorAt(int index) {
      final colors = theme.rowColors;
      if (colors != null && colors.isNotEmpty) {
        return colors[index % colors.length];
      }
      return theme.rowColor;
    }

    return List.generate(count, (index) {
      final cells = <DataCell>[];
      if (widget.selectable) cells.add(shimmerCell(unitWidth));
      if (widget.hasIndex) cells.add(shimmerCell(unitWidth));
      for (final col in _columns) {
        if (col.hidden) continue;
        cells.add(shimmerCell(usableWidth * (col.weight / _totalWeight)));
      }
      return DataRow(
        cells: cells,
        color: WidgetStateProperty.resolveWith<Color?>(
          (states) => rowColorAt(index),
        ),
      );
    });
  }

  Widget _buildPaginationBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      color: widget.theme.paginationBackgroundColor,
      child: SHTableTabs(
        pagesCount: _lastPage,
        currentPage: _currentPage,
        direction: widget.direction,
        theme: widget.theme,
        labels: widget.paginationLabels,
        windowSize: widget.paginationWindowSize,
        onBack: _controller.previousPage,
        onNext: _controller.nextPage,
        onTab: _controller.goToPage,
      ),
    );
  }

  void _singleItemCheck(bool? value, int globalIndex) {
    if (globalIndex < 0 || globalIndex >= _checkStatus.length) return;
    final checked = value ?? false;
    if (widget.singleSelect && checked) {
      // Checking a row replaces the previous selection, so every other
      // checkbox is cleared before this one is set.
      _checkStatus = List<bool>.filled(widget.rows.length, false);
      _checkStatus[globalIndex] = true;
      _checkAll = false;
      _controller.selectOnly(globalIndex);
    } else {
      _checkStatus[globalIndex] = checked;
      checked
          ? _controller.selectItem(globalIndex)
          : _controller.deselectItem(globalIndex);
    }
    if (mounted) setState(() {});
  }

  void _checkAllItems(bool? value) {
    final checked = value ?? false;
    _checkStatus = List<bool>.filled(widget.rows.length, checked);
    _checkAll = checked;
    checked
        ? _controller.selectAll(widget.rows.length)
        : _controller.clearSelection();
    if (mounted) setState(() {});
  }
}
