import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shtable/shtable.dart';

const _columns = [
  SHColumn(id: 'name', title: 'Name', weight: 3),
  SHColumn(id: 'price', title: 'Price', weight: 2, priceFormat: true),
  SHColumn(id: 'qty', title: 'Qty', weight: 1, countFormat: true),
];

List<Map<String, String>> _rows(int n) => List.generate(
      n,
      (i) => {
        'name': 'Item $i',
        'price': '${(i + 1) * 1000}',
        'qty': '${i + 1}.0',
      },
    );

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(
        body: Column(children: [child]),
      ),
    );

/// The data rows on screen, across however many [DataTable]s draw them.
List<DataRow> _dataRows(WidgetTester tester) => [
      for (final table in tester.widgetList<DataTable>(find.byType(DataTable)))
        ...table.rows,
    ];

/// Mimics an app's own thin wrapper around [SHTable] (e.g. an
/// `AppDataTable`): it constructs the [SHTable] widget from inside its own
/// `build()`, one element deeper than whoever else in the tree also listens
/// to [controller]. That extra layer is what makes a sibling listener's
/// `setState()` land outside the current build target's subtree when
/// [SHTable] recomputes total pages mid-build.
class _TableWrapper extends StatelessWidget {
  const _TableWrapper({required this.controller, required this.rowCount});

  final SHTableController controller;
  final int rowCount;

  @override
  Widget build(BuildContext context) {
    return SHTable(
      controller: controller,
      columns: _columns,
      rows: _rows(rowCount),
      pagination: true,
      maxPageItems: 10,
    );
  }
}

void main() {
  testWidgets('renders headers and rows', (tester) async {
    final controller = SHTableController();
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(3),
          pagination: false,
        ),
      ),
    );

    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Price'), findsOneWidget);
    expect(find.text('Item 0'), findsOneWidget);
    // priceFormat: 1000 -> "1,000"
    expect(find.text('1,000'), findsOneWidget);
    // countFormat: "1.0" -> "1"
    expect(find.text('1'), findsWidgets);
  });

  testWidgets(
      'theme.rowColors cycles per row and selected rows stay selectedRowColor',
      (tester) async {
    final controller = SHTableController();
    const colors = [Color(0xFFFFFFFF), Color(0xFFEEEEEE), Color(0xFFDDDDDD)];
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(5),
          theme: SHTableTheme.light.copyWith(rowColors: colors),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Color? rowColorAt(int rowIndex) {
      return _dataRows(tester)[rowIndex].color?.resolve(<WidgetState>{});
    }

    expect(rowColorAt(0), colors[0]);
    expect(rowColorAt(1), colors[1]);
    expect(rowColorAt(2), colors[2]);
    expect(rowColorAt(3), colors[0]); // cycles back around
    expect(rowColorAt(4), colors[1]);

    // Select row 0 (checkbox 0 is the header select-all).
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pumpAndSettle();

    expect(rowColorAt(0), SHTableTheme.light.selectedRowColor);
  });

  testWidgets('decoration wraps the table and still renders content',
      (tester) async {
    final controller = SHTableController();
    const decoration = BoxDecoration(
      border: Border.fromBorderSide(BorderSide(color: Colors.red, width: 3)),
      borderRadius: BorderRadius.all(Radius.circular(4)),
    );

    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(3),
          decoration: decoration,
        ),
      ),
    );

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Container && widget.decoration == decoration,
      ),
      findsOneWidget,
    );
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Item 0'), findsOneWidget);
    // The border narrows the space available to the table; it must be
    // accounted for rather than laid out against the table's own width.
    expect(tester.takeException(), isNull);
  });

  testWidgets('select-all checks every row and updates controller',
      (tester) async {
    final controller = SHTableController();
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(5),
        ),
      ),
    );

    // The first checkbox is the header select-all.
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(controller.selectedCount, 5);
    expect(controller.hasSelection, isTrue);
  });

  testWidgets('singleSelect keeps only the last checked row selected',
      (tester) async {
    final controller = SHTableController();
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(5),
          singleSelect: true,
        ),
      ),
    );

    // No header select-all in single-select mode: one checkbox per row.
    expect(find.byType(Checkbox), findsNWidgets(5));

    await tester.tap(find.byType(Checkbox).at(0));
    await tester.pumpAndSettle();
    expect(controller.selectedIndexes, [0]);

    // Checking another row deselects the first one.
    await tester.tap(find.byType(Checkbox).at(2));
    await tester.pumpAndSettle();
    expect(controller.selectedIndexes, [2]);
    expect(tester.widget<Checkbox>(find.byType(Checkbox).at(0)).value, isFalse);
    expect(tester.widget<Checkbox>(find.byType(Checkbox).at(2)).value, isTrue);

    // Unchecking the selected row clears the selection.
    await tester.tap(find.byType(Checkbox).at(2));
    await tester.pumpAndSettle();
    expect(controller.hasSelection, isFalse);
    expect(tester.widget<Checkbox>(find.byType(Checkbox).at(2)).value, isFalse);
  });

  testWidgets('selectable: false hides the checkbox column entirely',
      (tester) async {
    final controller = SHTableController();
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(5),
          selectable: false,
        ),
      ),
    );

    expect(find.byType(Checkbox), findsNothing);
    expect(controller.selectedCount, 0);
    expect(controller.hasSelection, isFalse);
  });

  testWidgets('onRowTap fires with global index and row, hover highlights',
      (tester) async {
    final controller = SHTableController();
    final tappedIndexes = <int>[];
    final tappedRows = <Map<String, String>>[];

    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(15),
          pagination: true,
          maxPageItems: 10,
          onRowTap: (index, row) {
            tappedIndexes.add(index);
            tappedRows.add(row);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Item 2'));
    await tester.pumpAndSettle();
    expect(tappedIndexes, [2]);
    expect(tappedRows.single['name'], 'Item 2');

    // Indexes stay global on later pages.
    controller.nextPage();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Item 12'));
    await tester.pumpAndSettle();
    expect(tappedIndexes.last, 12);
    expect(tappedRows.last['name'], 'Item 12');

    // Hovered unselected rows resolve to hoverRowColor; without hover they
    // keep the plain row color.
    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(
      table.rows.first.color?.resolve({WidgetState.hovered}),
      SHTableTheme.light.hoverRowColor,
    );
    expect(
      table.rows.first.color?.resolve(<WidgetState>{}),
      SHTableTheme.light.rowColor,
    );
  });

  testWidgets('rows are not tappable without onRowTap', (tester) async {
    final controller = SHTableController();
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(3),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_dataRows(tester).first.onSelectChanged, isNull);
    // Cells stay selectable text when rows are not tappable.
    expect(find.byType(SelectableText), findsWidgets);
  });

  testWidgets('isLoading shows shimmer placeholder rows instead of data',
      (tester) async {
    final controller = SHTableController();

    Widget build({required bool isLoading}) => _wrap(
          SHTable(
            controller: controller,
            columns: _columns,
            rows: _rows(3),
            pagination: true,
            maxPageItems: 10,
            shimmerRowCount: 4,
            isLoading: isLoading,
          ),
        );

    await tester.pumpWidget(build(isLoading: true));
    await tester.pump();

    expect(find.byType(Shimmer), findsWidgets);
    expect(find.text('Name'), findsOneWidget); // header stays visible
    expect(find.text('Item 0'), findsNothing); // no data rows
    expect(find.byType(SHTableTab), findsNothing); // footer hidden

    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.rows.length, 4); // shimmerRowCount placeholder rows

    // Loading finished: data renders, shimmer and footer come back.
    await tester.pumpWidget(build(isLoading: false));
    await tester.pumpAndSettle();

    expect(find.byType(Shimmer), findsNothing);
    expect(find.text('Item 0'), findsOneWidget);
    expect(find.byType(SHTableTab), findsWidgets);
  });

  testWidgets('tapping a sortable header sorts, tapping again reverses',
      (tester) async {
    const sortableColumns = [
      SHColumn(id: 'name', title: 'Name', weight: 3, sortable: true),
      SHColumn(
        id: 'price',
        title: 'Price',
        weight: 2,
        sortable: true,
        priceFormat: true,
      ),
    ];
    final rows = [
      {'name': 'Charlie', 'price': '200'},
      {'name': 'alpha', 'price': '1000'},
      {'name': 'Bravo', 'price': '30'},
    ];
    final controller = SHTableController();

    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: sortableColumns,
          rows: rows,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // With selectable and hasIndex on, user cells start at index 2.
    List<String> columnValues(int cellIndex) {
      return _dataRows(tester)
          .map(
            (r) =>
                ((r.cells[cellIndex].child as SizedBox).child as SelectableText)
                    .data!,
          )
          .toList();
    }

    expect(columnValues(2), ['Charlie', 'alpha', 'Bravo']); // original order

    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    expect(controller.sortColumnId, 'name');
    expect(controller.sortAscending, isTrue);
    expect(columnValues(2), ['alpha', 'Bravo', 'Charlie']); // case-insensitive

    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    expect(controller.sortAscending, isFalse); // reversed
    expect(columnValues(2), ['Charlie', 'Bravo', 'alpha']);

    await tester.tap(find.text('Price'));
    await tester.pumpAndSettle();
    expect(controller.sortColumnId, 'price');
    expect(controller.sortAscending, isTrue); // new column restarts ascending
    expect(columnValues(3), ['30', '200', '1,000']); // numeric, not lexicographic
  });

  testWidgets('pagination: false renders every row, not just maxPageItems',
      (tester) async {
    // Regression test: rows used to be sliced to maxPageItems even with
    // pagination off, silently hiding the rest with no page bar to reach
    // them.
    final controller = SHTableController();
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(15),
          pagination: false,
          maxPageItems: 10,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Item 0'), findsOneWidget);
    // Rows are built lazily, so the last one appears after scrolling to it.
    await tester.scrollUntilVisible(
      find.text('Item 14'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Item 14'), findsOneWidget);
    expect(find.text('16'), findsNothing); // no padding rows
    expect(controller.totalPages, 1);
  });

  testWidgets('pagination computes total pages and navigates', (tester) async {
    final controller = SHTableController();
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(25),
          pagination: true,
          maxPageItems: 10,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.totalPages, 3); // ceil(25 / 10)
    expect(controller.currentPage, 1);

    controller.nextPage();
    await tester.pumpAndSettle();
    expect(controller.currentPage, 2);
  });

  testWidgets('paginationBuilder replaces the built-in bar and drives paging',
      (tester) async {
    final controller = SHTableController();
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(15),
          pagination: true,
          maxPageItems: 10,
          paginationBuilder: (context) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: const Key('custom-prev'),
                icon: const Icon(Icons.chevron_left),
                onPressed:
                    controller.hasPreviousPage ? controller.previousPage : null,
              ),
              Text('page ${controller.currentPage}/${controller.totalPages}'),
              IconButton(
                key: const Key('custom-next'),
                icon: const Icon(Icons.chevron_right),
                onPressed: controller.hasNextPage ? controller.nextPage : null,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The built-in page-tab widget never gets built.
    expect(find.byType(SHTableTab), findsNothing);
    expect(find.text('page 1/2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('custom-next')));
    await tester.pumpAndSettle();

    expect(controller.currentPage, 2);
    expect(find.text('page 2/2'), findsOneWidget);
  });

  testWidgets('search narrows the visible rows via controller',
      (tester) async {
    final controller = SHTableController();
    await tester.pumpWidget(
      _wrap(
        SHTable(
          controller: controller,
          columns: _columns,
          rows: _rows(20),
          pagination: true,
          maxPageItems: 10,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.totalPages, 2);

    controller.searchFor('Item 1', 'name'); // Item 1, 10..19 => 11 matches
    await tester.pumpAndSettle();
    expect(controller.totalPages, 2);
    expect(controller.currentPage, 1);
  });

  testWidgets(
      'growing past a page boundary does not crash a sibling listener',
      (tester) async {
    // Regression test: a table sitting at exactly one page (10/10 items)
    // that grows past the page boundary (11 items -> 2 pages) used to throw
    // "setState() or markNeedsBuild() called during build" in any sibling
    // widget (e.g. a selected-rows action bar) listening to the same
    // controller via ListenableBuilder, because SHTable.didUpdateWidget
    // called controller.setTotalPages -> notifyListeners synchronously
    // mid-build, after that sibling had already built this frame. Reproducing
    // it requires SHTable to sit behind its own wrapper widget (see
    // _TableWrapper) -- when SHTable is a *direct* child alongside the
    // listener, Flutter's "currently building" element is still their common
    // parent while didUpdateWidget runs, which happens to keep the sibling
    // in scope; a wrapper narrows that scope to just the wrapper's subtree,
    // which is exactly the shape a real app's own table wrapper has.
    final controller = SHTableController();
    var rowCount = 10;
    late StateSetter setOuterState;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setOuterState = setState;
              return Column(
                children: [
                  _TableWrapper(controller: controller, rowCount: rowCount),
                  ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) =>
                        Text('selected: ${controller.selectedCount}'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.totalPages, 1);

    setOuterState(() => rowCount = 11);
    await tester.pump(); // used to throw during this build pass
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(controller.totalPages, 2);
  });
}
