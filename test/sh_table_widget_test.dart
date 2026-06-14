import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
