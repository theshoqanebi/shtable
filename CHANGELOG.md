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
