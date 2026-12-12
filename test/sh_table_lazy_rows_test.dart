import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shtable/shtable.dart';

const _columns = [
  SHColumn(id: 'name', title: 'Name', weight: 3),
  SHColumn(id: 'qty', title: 'Qty', weight: 1),
];

void main() {
  late SHTableController controller;
  late ScrollController scroll;
  setUp(() {
    controller = SHTableController();
    scroll = ScrollController();
  });
  tearDown(() {
    controller.dispose();
    scroll.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    int rows = 1000,
    bool pagination = false,
    bool fixedHeader = true,
    double bottomPadding = 0,
    ScrollController? scrollController,
    void Function(int, Map<String, String>)? onRowTap,
  }) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SHTable(
                  controller: controller,
                  columns: _columns,
                  rows: [
                    for (var i = 0; i < rows; i++)
                      {'name': 'Item $i', 'qty': '$i'},
                  ],
                  pagination: pagination,
                  maxPageItems: 30,
                  fixedHeader: fixedHeader,
                  bottomPadding: bottomPadding,
                  scrollController: scrollController ?? scroll,
                  onRowTap: onRowTap,
                ),
              ],
            ),
          ),
        ),
      );

  for (final fixedHeader in [true, false]) {
    testWidgets('builds only rows near the view (fixedHeader: $fixedHeader)',
        (tester) async {
      await pump(tester, fixedHeader: fixedHeader);
      expect(find.text('Item 0'), findsOneWidget);
      expect(find.byType(DataTable).evaluate().length, lessThan(40));

      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.text('Item 999'), findsOneWidget);
      expect(find.text('Item 0'), findsNothing);
      expect(find.byType(DataTable).evaluate().length, lessThan(40));
    });
  }

  testWidgets('scrolled rows keep their global index', (tester) async {
    int? tapped;
    await pump(tester, onRowTap: (index, _) => tapped = index);
    scroll.jumpTo(5000);
    await tester.pump();

    final hit = find.textContaining('Item ').hitTestable().at(2);
    final index =
        int.parse(tester.widget<Text>(hit).data!.replaceFirst('Item ', ''));
    expect(index, greaterThan(50));
    await tester.tap(hit);
    expect(tapped, index);

    final row = find.ancestor(of: hit, matching: find.byType(DataTable));
    final box = find.descendant(of: row, matching: find.byType(Checkbox));
    await tester.tap(box);
    await tester.pump();
    expect(controller.selectedIndexes, [index]);
    expect(tester.widget<Checkbox>(box).value, isTrue);
  });

  testWidgets('opens at the offset of the scroll controller', (tester) async {
    final restored = ScrollController(initialScrollOffset: 3000);
    addTearDown(restored.dispose);
    await pump(tester, scrollController: restored);
    expect(restored.offset, 3000);
    expect(find.text('Item 0'), findsNothing);
  });

  for (final pagination in [false, true]) {
    testWidgets('bottomPadding clears the end (pagination: $pagination)',
        (tester) async {
      await pump(tester, rows: 30, pagination: pagination);
      await tester.pumpAndSettle();
      final without = scroll.position.maxScrollExtent;
      await pump(
        tester,
        rows: 30,
        pagination: pagination,
        bottomPadding: 80,
      );
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(scroll.position.maxScrollExtent, closeTo(without + 80, 0.5));
      expect(
        tester.getBottomLeft(find.text('Item 29')).dy,
        lessThanOrEqualTo(600 - 80),
      );
    });
  }
}
