/// SHTable — a configurable, paginated, selectable [DataTable] widget for
/// Flutter with weighted columns, an index column, search and full theming.
///
/// Import the package and use [SHTable] with an [SHTableController] and a list
/// of [SHColumn] definitions:
///
/// ```dart
/// import 'package:shtable/shtable.dart';
/// ```
library shtable;

export 'src/sh_table.dart' show SHTable;
export 'src/sh_table_controller.dart' show SHTableController;
export 'src/sh_table_theme.dart' show SHTableTheme, SHTablePaginationLabels;
export 'src/models/sh_column.dart' show SHColumn;

// Lower-level building blocks, exported for advanced/custom usage.
export 'src/widgets/sh_table_tab.dart' show SHTableTab;
export 'src/widgets/sh_table_tabs.dart' show SHTableTabs;
export 'src/builders/sh_table_column_builder.dart' show SHTableColumnBuilder;
export 'src/builders/sh_table_row_builder.dart' show SHTableRowBuilder;
