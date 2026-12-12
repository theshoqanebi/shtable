## 0.11.0

- Add `SHTable.resizableColumns` to let users resize columns by dragging the
  divider between two headers. One column widens and its neighbour narrows, so
  the table still fills its width.
- Add `SHTableController.columnWeights`, `setColumnWeights` and
  `resetColumnWeights` to save, restore and reset column sizes.

## 0.10.1

- Fix long jumps (dragging the scrollbar, `jumpTo`) freezing tables without
  pagination. Row heights are now known up front, so a jump no longer lays out
  every row on the way.
- Fix the scrollbar drifting when rows have different heights: the table now
  reports its exact scroll length.

## 0.10.0

- **Breaking:** without pagination, the header row now stays visible while the
  rows scroll. Set the new `SHTable.fixedHeader` to `false` to let it scroll
  away as before.
- Without pagination, build only the rows near the visible area, so long
  tables no longer draw every row up front. Each row is now its own
  `DataTable`, and a stateful `cellBuilder` widget can lose its state when its
  row scrolls far out of view. In a parent with unbounded height, every row is
  still built.
- Add `SHTable.scrollController`, to attach a scrollbar or restore a scroll
  position.
- Add `SHTable.bottomPadding`, so floating buttons do not cover the last row.
- `SHTableColumnBuilder` gains `buildSpacers()`, blank columns with the same
  widths as the header, for laying out rows apart from it.

## 0.9.0

- **Breaking:** migrate from `package:flutter/material.dart` to
  `package:material_ui`. Public APIs that take or return Material types now
  use the `material_ui` ones, so apps may need to migrate their imports too
  (`dart fix --apply --code=migrate_design_widgets`).
- **Breaking:** require Flutter 3.44 and Dart 3.12 or newer, as `material_ui`
  does.

## 0.8.0

- Add `SHColumn.cellBuilder` to render a column's cells as any widget (a
  status dot, an icon) in place of plain text. Search and sort still use the
  raw row value.
- Add `SHTable.rowIndicatorBuilder` to show a marker (status dot, icon)
  beside each row's checkbox, without widening the column.
- Add `SHTable.isRowMuted` and `SHTableTheme.mutedTextColor` to fade rows
  that are inactive.
- Fix tables with sortable columns growing wider than their parent (and
  getting clipped): the sort arrow's width is now reserved.

## 0.7.0

- Add `SHTable.singleSelect`. When enabled, checking a row automatically
  unchecks the previously selected row so at most one row is selected, and
  the header select-all checkbox is hidden. Backed by the new
  `SHTableController.selectOnly(index)`, which replaces the whole selection
  with a single index.
- `SHTableColumnBuilder` gains a `showSelectAll` flag (default `true`) to
  render the selection column without its header checkbox.

## 0.6.0

- Add `SHTable.onRowTap`, called with the row's global index (the same
  indexing selection uses) and the row map. Tappable rows highlight with
  the new `SHTableTheme.hoverRowColor` while the pointer hovers over them;
  selected rows keep `selectedRowColor`. Tapping a row does not change the
  selection. While `onRowTap` is set, cell text renders as plain
  (non-selectable) `Text` so taps reach the row instead of the
  text-selection handles.

## 0.5.0

- Add header-tap sorting: mark a column `sortable: true` and tapping its
  header sorts ascending, tapping again reverses, with the standard
  `DataTable` sort arrow. Values that parse as numbers compare numerically,
  everything else case-insensitively as text. Sort state lives in
  `SHTableController` (`sortColumnId`, `sortAscending`, `hasSort`) with
  `sortBy` / `clearSort` for programmatic control. Sorting resets to the
  first page and clears the selection.
- Add a shimmer loading state: set `SHTable.isLoading` and data rows are
  replaced with shimmering placeholder bars (`shimmerRowCount` of them,
  defaulting to `maxPageItems`) while the header stays visible and the
  pagination footer hides. Colors are themeable via
  `SHTableTheme.shimmerBaseColor` / `shimmerHighlightColor`. Adds a
  dependency on `shimmer: ^4.0.0`.

## 0.4.1

- Fix: with `pagination: false`, `SHTable` now renders every (filtered) row.
  Previously rows were still sliced to `maxPageItems`, silently hiding
  everything past the first page with no page bar to reach it. When
  pagination is off, `maxPageItems` is ignored and
  `SHTableController.totalPages` stays at 1. Total pages are also recomputed
  when `pagination` or `maxPageItems` change at runtime.

## 0.4.0

- Add `SHTable.decoration` for an optional border, background color,
  gradient or box shadow painted around the table, independent of `theme`.
  Any border width is accounted for automatically when sizing columns.
- Add `SHTableTheme.rowColors`, an optional list of colors cycled through
  for unselected row backgrounds (zebra/alternating striping, or any
  repeating N-color pattern), indexed by each row's position across the full
  (filtered) row set so the pattern stays continuous across pages. Selected
  rows are unaffected -- they always use `selectedRowColor`.

## 0.3.0

- Add `SHTable.paginationBuilder` to let consumers build their own pagination
  UI in place of the built-in page bar. Rows are still paginated by
  `controller` and `maxPageItems` exactly as before; drive your UI with the
  same `SHTableController` instance you already pass to `SHTable`.
- Add `SHTableController.hasPreviousPage` / `hasNextPage` convenience getters
  for enabling/disabling next/previous controls.

## 0.2.0

- Add `SHTable.selectable` (default `true`). Set to `false` to omit the
  leading checkbox column from the header and every row and prevent rows
  from being selected through the UI -- useful for read-only tables.

## 0.1.1

- Fix: `SHTableController.notifyListeners` now defers to the end of the
  current frame when called during the build/layout/paint phase (e.g. from
  `SHTable.didUpdateWidget` when the row count crosses a page boundary),
  instead of notifying synchronously. Fixes a "setState() or markNeedsBuild()
  called during build" crash in apps where another widget listens to the same
  controller behind its own wrapper around `SHTable`.

## 0.1.0

Initial release.

- `SHTable` widget: weighted columns, optional index column, row selection with
  checkboxes, and optional windowed pagination.
- `SHTableController` (`ChangeNotifier`): pagination, search/filter and selection
  state, decoupled from the widget.
- `SHColumn` model with weight, hidden, numeric, price and count formatting.
- `SHTableTheme` for full visual customization (colors, font, radius, sizes).
- Configurable `TextDirection` and localizable pagination labels
  (`SHTablePaginationLabels`, with an `arabic` preset).
- Decoupled from any host application; no hard-coded package imports.
