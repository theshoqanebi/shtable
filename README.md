# SHTable

A configurable, paginated, selectable `DataTable` widget for Flutter.

SHTable wraps Material's `DataTable` and adds the pieces apps usually have to
rebuild by hand: a checkbox/select-all column, an optional index column,
weighted column widths that fill the available space, client-side pagination
with a windowed page bar, per-column price/count formatting, search/filtering,
and full theming including RTL/LTR direction and localized pagination labels.

All interactive state lives in an `SHTableController` (a `ChangeNotifier`), so
selection, search and the current page can be shared with the rest of your UI.

## Features

- Weighted columns — each column's width is `tableWidth * weight / totalWeight`.
- Built-in selection — per-row checkboxes plus a header select-all; set
  `selectable: false` to drop the checkbox column and disable selection, or
  `singleSelect: true` to allow only one selected row at a time.
- Optional 1-based index column with a customizable header label.
- Client-side pagination with a sliding page window, first/last shortcuts and
  ellipses; optionally pads short pages to a fixed height. Swap in your own
  pagination UI with `paginationBuilder`.
- Search/filter on any column, case-insensitive, driven by the controller.
- Header-tap sorting on columns marked `sortable` — tap again to reverse;
  numeric values compare numerically, text case-insensitively. Also drivable
  programmatically via `controller.sortBy` / `clearSort`.
- Value formatting per column: thousands separators (`priceFormat`) and
  trailing-`.0` trimming (`countFormat`).
- Full theming via `SHTableTheme` (colors, font, radius, sizes) with `light`
  and `dark` presets, an optional `rowColors` list for zebra/alternating row
  backgrounds, and an optional `decoration` (border, background, shadow)
  painted around the table.
- Shimmer loading state via `isLoading` — themeable placeholder rows while
  data is being fetched.
- Tappable rows via `onRowTap` with hover highlighting
  (`theme.hoverRowColor`).
- Custom cell widgets via `SHColumn.cellBuilder` (status dots, icons).
- A per-row marker beside the checkbox via `rowIndicatorBuilder`.
- Faded inactive rows via `isRowMuted` (`theme.mutedTextColor`).
- Configurable `TextDirection` and localizable pagination labels
  (`SHTablePaginationLabels`, with an `arabic` preset).

## Installation

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  shtable: ^0.6.0
```

Then import it:

```dart
import 'package:shtable/shtable.dart';
```

## Quick start

```dart
final controller = SHTableController();

final columns = const [
  SHColumn(id: 'name',  title: 'Name',  weight: 3),
  SHColumn(id: 'price', title: 'Price', weight: 2, priceFormat: true),
  SHColumn(id: 'qty',   title: 'Qty',   weight: 1, countFormat: true, isNumeric: true),
];

final rows = <Map<String, String>>[
  {'name': 'Widget', 'price': '12000', 'qty': '3.0'},
  {'name': 'Gadget', 'price': '4500',  'qty': '1.5'},
];

// SHTable expands to fill its parent by default, so place it inside a Column.
Column(
  children: [
    SHTable(
      controller: controller,
      columns: columns,
      rows: rows,
      hasIndex: true,
      pagination: true,
      maxPageItems: 10,
    ),
  ],
);
```

> SHTable wraps itself in an `Expanded` by default. Put it inside a
> `Column`/`Row`/`Flex`, or pass `expanded: false` to use it elsewhere.

A complete, runnable demo (search, selection, pagination, theme and RTL/LTR
toggles) lives in [`example/`](example/lib/main.dart).

## Searching and selection

Drive search and read selection from the controller:

```dart
// Filter the 'name' column.
controller.searchFor(query, 'name');
controller.clearSearch();

// React to selection (e.g. enable a bulk-delete button).
controller.addListener(() {
  final selected = controller.selectedIndexes; // global row indexes
  print('${controller.selectedCount} rows selected');
});
```

Selection indexes are global across the filtered row set, not per page.

Pass `selectable: false` to hide the checkbox column and prevent rows from
being selected through the UI (e.g. a read-only table):

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  selectable: false,
);
```

Pass `singleSelect: true` to allow only one selected row at a time. Checking
a row automatically unchecks the previously selected one, and the header
select-all checkbox is hidden:

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  singleSelect: true,
);

// The selected row's global index, if any.
final selected = controller.selectedIndexes.firstOrNull;
```

`SHTableController.selectOnly(index)` does the same programmatically.

## Row taps and hover

Pass `onRowTap` to make rows tappable — the callback receives the row's
global index (the same indexing selection uses) and the row map itself, and
rows highlight with `theme.hoverRowColor` while the pointer hovers over them
(selected rows keep `selectedRowColor`):

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  onRowTap: (index, row) => openDetails(row),
);
```

Tapping a row does not change the selection — checkboxes remain the only
selection UI. While `onRowTap` is set, cell text renders as plain
(non-selectable) text so taps reach the row instead of the text-selection
handles.

## Sorting

Mark a column `sortable: true` and its header becomes tappable: the first tap
sorts ascending, tapping the same header again reverses the direction, and
the standard `DataTable` sort arrow shows the active column and direction.
Values that parse as numbers are compared numerically; everything else is
compared case-insensitively as text.

```dart
const columns = [
  SHColumn(id: 'name',  title: 'Name',  weight: 3, sortable: true),
  SHColumn(id: 'price', title: 'Price', weight: 2, sortable: true, priceFormat: true),
];
```

You can also drive sorting programmatically through the controller:

```dart
controller.sortBy('price');                   // ascending
controller.sortBy('price');                   // same column again -> reversed
controller.sortBy('price', ascending: false); // force a direction
controller.clearSort();                       // restore original order
```

Sorting resets to the first page and clears the current selection, since row
indexes change meaning once rows reorder.

## Theming

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  theme: SHTableTheme.light.copyWith(
    headingRowColor: const Color(0xFF1B4332),
    selectedRowColor: const Color(0xFF2D6A4F),
    fontFamily: 'Cairo',
    borderRadius: 12,
  ),
);
```

`SHTableTheme.light` and `SHTableTheme.dark` are provided as starting points;
use `copyWith` to override individual values.

Pass `theme.rowColors` for zebra/alternating row backgrounds (or any
repeating N-color pattern) instead of a single flat `rowColor`. Rows cycle
through the list by their position across the full (filtered) row set, so
the pattern stays continuous across page boundaries. Selected rows are
unaffected — they always use `selectedRowColor`, exactly as without
`rowColors`:

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  theme: SHTableTheme.light.copyWith(
    rowColors: [Colors.white, Colors.grey.shade100],
  ),
);
```

Pass `decoration` for a border, background or shadow around the table itself
(independent of `theme`, which colors the heading/rows/checkboxes):

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  decoration: BoxDecoration(
    border: Border.all(color: Colors.grey.shade300),
    borderRadius: BorderRadius.circular(8),
    boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black26)],
  ),
);
```

Any border width in `decoration` is accounted for automatically when sizing
columns. For rounded corners to line up with the clipped heading/row
backgrounds, give `decoration` a `borderRadius` matching `theme.borderRadius`.

## Loading state

Set `isLoading: true` while fetching data and the table shows shimmering
placeholder bars (via [`shimmer`](https://pub.dev/packages/shimmer)) in place
of data rows — the header stays visible and the pagination footer is hidden
until loading finishes. `shimmerRowCount` controls how many placeholder rows
render (defaults to `maxPageItems`), and the shimmer colors are themeable via
`theme.shimmerBaseColor` / `theme.shimmerHighlightColor`:

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows, // typically still empty while loading
  pagination: true,
  isLoading: _isFetching,
  shimmerRowCount: 6,
);
```

Placeholder rows follow the same `rowColors` striping as real rows, so the
skeleton matches the loaded table.

## Custom pagination UI

Rows are always paginated by `controller` and `maxPageItems`; by default
`SHTable` renders its own page bar for that state. Pass `paginationBuilder` to
render your own UI instead — it replaces the built-in bar, and since it's the
same `controller` you passed to `SHTable`, you drive it directly with
`previousPage()` / `nextPage()` / `goToPage(page)` and read `currentPage` /
`totalPages` / `hasPreviousPage` / `hasNextPage`:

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

`SHTable` already listens to `controller` and rebuilds (calling
`paginationBuilder` again) whenever it changes, so there's no need to wrap it
in your own listener. `pagination` still controls whether the footer —
built-in or custom — renders at all.

## Right-to-left and localization

```dart
SHTable(
  controller: controller,
  columns: columns,
  rows: rows,
  direction: TextDirection.rtl,
  paginationLabels: SHTablePaginationLabels.arabic, // « السابق / التالي »
  theme: SHTableTheme.light.copyWith(fontFamily: 'Cairo'),
);
```

Provide your own `SHTablePaginationLabels(previous: ..., next: ...)` for any
other language.

## Column model

```dart
SHColumn(
  id: 'price',        // key used to look up the value in each row map
  title: 'Price',     // header text
  weight: 2,          // relative width
  isNumeric: true,    // numeric header alignment
  priceFormat: true,  // 12000 -> "12,000"
  countFormat: false, // 1.0 -> "1", 1.5 -> "1.5"
  hidden: false,      // exclude from layout/rendering
  sortable: true,     // tap header to sort; tap again to reverse
);
```

## API overview

| Type | Purpose |
| --- | --- |
| `SHTable` | The table widget. |
| `SHTableController` | Pagination, search, sort and selection state (`ChangeNotifier`). |
| `SHColumn` | Column definition (id, title, weight, formatting). |
| `SHTableTheme` | Colors, font and sizing; `light` / `dark` presets + `copyWith`. |
| `SHTablePaginationLabels` | Localized previous/next labels; `arabic` preset. |

Lower-level building blocks (`SHTableTab`, `SHTableTabs`,
`SHTableColumnBuilder`, `SHTableRowBuilder`) are also exported for custom
layouts.

## Testing

```bash
flutter test
```

The package ships with unit tests for the controller and widget tests covering
rendering, selection, pagination and search.

## License

MIT — see [LICENSE](LICENSE).
