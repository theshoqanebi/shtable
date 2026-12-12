# SHTable

A configurable, paginated, selectable `DataTable` widget for Flutter.

![SHTable with a sorted column, two selected rows, row markers, custom cells and the page bar](doc/screenshots/overview.png)

SHTable wraps Material's `DataTable` and adds the pieces apps usually have to
rebuild by hand: a checkbox/select-all column, an optional index column,
weighted column widths that fill the available space, client-side pagination
with a windowed page bar, per-column price/count formatting, search/filtering,
and full theming including RTL/LTR direction and localized pagination labels.

All interactive state lives in an `SHTableController` (a `ChangeNotifier`), so
selection, search and the current page can be shared with the rest of your UI.

| Right-to-left | Dark theme | Loading |
| --- | --- | --- |
| ![Arabic right-to-left table](doc/screenshots/rtl-arabic.png) | ![Dark theme](doc/screenshots/dark.png) | ![Shimmer loading rows](doc/screenshots/loading.png) |

## Features

- Weighted columns — each column's width is `tableWidth * weight / totalWeight`.
- Optional column resizing by dragging the header dividers.
- Built-in selection — per-row checkboxes plus a header select-all, or one row
  at a time with `singleSelect: true`.
- Optional 1-based index column with a customizable header label.
- Client-side pagination with a sliding page window, first/last shortcuts and
  ellipses, or your own pagination UI.
- Without pagination, a header that stays visible and rows built only as they
  scroll into view.
- Search on any column, case-insensitive, driven by the controller.
- Header-tap sorting on columns marked `sortable`.
- Value formatting per column: thousands separators and trailing-`.0` trimming.
- Custom cell widgets, a marker beside each checkbox, and faded inactive rows.
- Tappable rows with hover highlighting.
- Shimmer loading state.
- Theming via `SHTableTheme` with `light` and `dark` presets, zebra striping and
  an optional `decoration` around the table.
- Configurable `TextDirection` and localizable pagination labels, with an
  `arabic` preset.

## Installation

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  shtable: ^0.11.0
```

Then import it:

```dart
import 'package:shtable/shtable.dart';
```

Requires Flutter 3.44 (Dart 3.12) or newer.

## Quick start

```dart
final controller = SHTableController();

const columns = [
  SHColumn(id: 'name', title: 'Name', weight: 3),
  SHColumn(id: 'price', title: 'Price', weight: 2, priceFormat: true),
  SHColumn(id: 'qty', title: 'Qty', weight: 1, countFormat: true, isNumeric: true),
];

final rows = <Map<String, String>>[
  {'name': 'Widget', 'price': '12000', 'qty': '3.0'},
  {'name': 'Gadget', 'price': '4500', 'qty': '1.5'},
];

// SHTable expands to fill its parent by default, so place it inside a Column.
Column(
  children: [
    SHTable(
      controller: controller,
      columns: columns,
      rows: rows,
      pagination: true,
      maxPageItems: 10,
    ),
  ],
);
```

> SHTable wraps itself in an `Expanded` by default. Put it inside a
> `Column`/`Row`/`Flex`, or pass `expanded: false` to use it elsewhere.

Create the controller once (for example in a `State`) and `dispose()` it with
the widget that owns it.

## Running the example

The [`example/`](example/lib/main.dart) app shows search, sorting, selection,
pagination, row markers, custom cells, loading, the dark theme and an Arabic
right-to-left mode. It is committed without platform folders, so generate the
one you want first:

```bash
cd example
flutter create --platforms=windows .   # or web, macos, linux, android, ios
flutter run
```

The screenshots above are rendered from it:

```bash
cd example
flutter test --update-goldens test/screenshots_test.dart
```

## Searching

Drive search from the controller. It filters one column at a time, returns to
the first page and clears the selection:

```dart
controller.searchFor(query, 'name');
controller.clearSearch();
```

## Selection

Rows are selected with their checkboxes. Listen to the controller to react:

```dart
controller.addListener(() {
  print('${controller.selectedCount} rows selected');
});
```

`controller.selectedIndexes` are positions in the **searched and sorted** rows,
counted across all pages. Apply both before looking a row up:

```dart
final visible = controller.applySort(controller.applySearch(rows));
final selectedRows = [
  for (final i in controller.selectedIndexes) visible[i],
];
```

Pass `singleSelect: true` to allow only one selected row at a time: checking a
row unchecks the previous one, and the header select-all checkbox is hidden.
Pass `selectable: false` to drop the checkbox column altogether.

`controller.clearSelection()` unticks every box. The other controller methods
(`selectItem`, `selectOnly`, `toggleItem`, `selectAll`, `deselectItem`) update
`selectedIndexes` and notify listeners, but **do not currently tick or untick
the table's checkboxes**.

## Sorting

Mark a column `sortable: true` and its header becomes tappable: the first tap
sorts ascending, tapping the same header again reverses the direction, and the
standard `DataTable` sort arrow shows the active column. Values that parse as
numbers are compared numerically; everything else is compared
case-insensitively as text.

```dart
const columns = [
  SHColumn(id: 'name', title: 'Name', weight: 3, sortable: true),
  SHColumn(id: 'price', title: 'Price', weight: 2, sortable: true, priceFormat: true),
];
```

You can also sort through the controller:

```dart
controller.sortBy('price');                   // ascending
controller.sortBy('price');                   // same column again: reversed
controller.sortBy('price', ascending: false); // force a direction
controller.clearSort();                       // restore the original order
```

Sorting returns to the first page and clears the selection, since row indexes
change meaning once rows reorder.

## Row appearance

### Custom cells

`cellBuilder` draws a widget in place of a column's text. Search and sorting
still use the raw value, and `priceFormat`/`countFormat` do not apply. Pass a
top-level or static function to keep the column `const`.

```dart
Widget levelCell(String value, Map<String, String> row) =>
    Chip(label: Text(value));

const column = SHColumn(
  id: 'level',
  title: 'Level',
  weight: 2,
  cellBuilder: levelCell,
);
```

### A marker beside the checkbox

`rowIndicatorBuilder` adds a small widget (about 12 logical pixels) beside each
row's checkbox without widening the column. Return `null` for no marker. It is
shown only while `selectable` is `true`.

### Inactive rows

`isRowMuted` fades the rows it returns `true` for: text takes
`theme.mutedTextColor` and custom cells become translucent. Muted rows can still
be selected and tapped.

A row map may hold keys that no column shows, which is a convenient place for
the state these callbacks read:

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows, // e.g. {'name': 'Lamp', 'status': 'discontinued'}
  isRowMuted: (row) => row['status'] == 'discontinued',
  rowIndicatorBuilder: (row) => row['status'] == 'discontinued'
      ? const Icon(Icons.pause_circle_outline, size: 12)
      : const Icon(Icons.circle, size: 8, color: Colors.green),
);
```

## Resizing columns

Pass `resizableColumns: true` to let users drag the divider between two column
headers. One column widens and its neighbour narrows, so the table always fills
its width. Columns stop at 48 logical pixels, and the checkbox and index
columns keep their size.

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  resizableColumns: true,
);
```

The sizes live in the controller as weights by column id, so an app can save
and restore them:

```dart
final saved = controller.columnWeights; // Map<String, double>
controller.setColumnWeights(saved);     // restore
controller.resetColumnWeights();        // back to each SHColumn.weight
```

## Row taps and hover

Pass `onRowTap` to make rows tappable. The callback receives the row's index
(the same indexing selection uses) and the row map, and rows highlight with
`theme.hoverRowColor` under the pointer (selected rows keep `selectedRowColor`):

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  onRowTap: (index, row) => openDetails(row),
);
```

Tapping a row does not change the selection. While `onRowTap` is set, cell text
is not selectable, so that taps reach the row.

## Pagination

Pagination is off by default. With `pagination: true`:

- `maxPageItems` sets the rows per page (default 10).
- `fillEmpty` (default `true`) pads a short last page with blank rows so every
  page is the same height.
- `paginationWindowSize` sets how many page numbers are visible (default 5).

The page bar scrolls with the table, below its last row.

### Custom pagination UI

`paginationBuilder` replaces the built-in page bar. Drive your own with the same
`controller`:

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  pagination: true,
  paginationBuilder: (context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        icon: const Icon(Icons.chevron_left),
        onPressed: controller.hasPreviousPage ? controller.previousPage : null,
      ),
      Text('${controller.currentPage} / ${controller.totalPages}'),
      IconButton(
        icon: const Icon(Icons.chevron_right),
        onPressed: controller.hasNextPage ? controller.nextPage : null,
      ),
    ],
  ),
);
```

`SHTable` already rebuilds, calling the builder again, whenever the controller
changes.

## Scrolling

Without pagination, the header stays in place while the rows scroll under it,
and only the rows near the visible area are built. Pass `fixedHeader: false` to
let the header scroll away with the rows.

This needs a bounded height, which the default `expanded: true` provides; with
`expanded: false`, wrap the table in something like an `Expanded` or a
`SizedBox`. Inside another scroll view every row is built and the header scrolls
away with them.

Two options work with and without pagination:

- `scrollController` attaches a scrollbar or restores a scroll position.
- `bottomPadding` leaves blank space at the end, so floating buttons do not
  cover the last row.

```dart
Expanded(
  child: Scrollbar(
    controller: scrollController,
    child: SHTable(
      controller: controller,
      columns: columns,
      rows: rows,
      scrollController: scrollController,
      bottomPadding: 80,
      expanded: false,
    ),
  ),
);
```

## Loading state

While `isLoading` is `true`, shimmering placeholder bars (via
[`shimmer`](https://pub.dev/packages/shimmer)) replace the data rows. The header
stays and the page bar is hidden. `shimmerRowCount` defaults to `maxPageItems`,
and the colors are `theme.shimmerBaseColor` / `theme.shimmerHighlightColor`.

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows, // typically still empty while loading
  isLoading: _isFetching,
  shimmerRowCount: 6,
);
```

## Theming

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  theme: SHTableTheme.light.copyWith(
    headingRowColor: const Color(0xFF1B4332),
    selectedRowColor: const Color(0xFF2D6A4F),
    borderRadius: 12,
  ),
);
```

`SHTableTheme.light` and `SHTableTheme.dark` are starting points; override
individual values with `copyWith`. `fontFamily` names a font your app declares;
the package ships none.

`rowColors` gives zebra (or any repeating) row backgrounds in place of the
single `rowColor`. The pattern runs across page boundaries, and selected rows
still use `selectedRowColor`:

```dart
theme: SHTableTheme.light.copyWith(
  rowColors: [Colors.white, Colors.grey.shade100],
),
```

`decoration` paints a border, background or shadow around the table itself.
Border width is accounted for when sizing columns; give it a `borderRadius`
matching `theme.borderRadius` so the corners line up:

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  decoration: BoxDecoration(
    border: Border.all(color: Colors.grey.shade300),
    borderRadius: BorderRadius.circular(8),
  ),
);
```

## Right-to-left and localization

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  direction: TextDirection.rtl,
  paginationLabels: SHTablePaginationLabels.arabic, // < السابق / التالي >
);
```

Provide your own `SHTablePaginationLabels(previous: ..., next: ...)` for any
other language. The index header is `indexLabel` (default `#`), and
`hasIndex: false` removes that column.

## Column model

```dart
SHColumn(
  id: 'price',        // key used to look up the value in each row map
  title: 'Price',     // header text
  weight: 2,          // relative width
  isNumeric: true,    // numeric DataColumn alignment
  priceFormat: true,  // '12000.4' -> '12,000' (rounded to a whole number)
  countFormat: false, // '1.0' -> '1', '1.5' -> '1.5'
  hidden: false,      // exclude from layout and rendering
  sortable: true,     // tap the header to sort
  cellBuilder: null,  // draw a widget instead of text
);
```

With `priceFormat` or `countFormat`, a value that is not a number shows as `0`.

## API overview

| Type | Purpose |
| --- | --- |
| `SHTable` | The table widget. |
| `SHTableController` | Pagination, search, sort, column size and selection state (`ChangeNotifier`). |
| `SHColumn` | Column definition (id, title, weight, formatting, custom cell). |
| `SHTableTheme` | Colors, font and sizing; `light` / `dark` presets and `copyWith`. |
| `SHTablePaginationLabels` | Previous/next labels; `arabic` preset. |

Lower-level building blocks (`SHTableTab`, `SHTableTabs`,
`SHTableColumnBuilder`, `SHTableRowBuilder`) are also exported for custom
layouts.

## Testing

```bash
flutter test
```

Covers the controller and, through widget tests, rendering, selection, sorting,
pagination, scrolling, column resizing, search, row taps, loading, custom cells,
row markers and muted rows.

## License

MIT — see [LICENSE](LICENSE).
