import 'package:flutter/rendering.dart' show RenderTable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';
import 'package:shtable/shtable.dart';

const _columns = [
  SHColumn(id: 'name', title: 'Name', weight: 3, sortable: true),
  SHColumn(id: 'qty', title: 'Qty', weight: 1, isNumeric: true, sortable: true),
  SHColumn(id: 'note', title: 'Note', weight: 2),
];

List<Map<String, String>> _rows(int n) => [
      for (var i = 0; i < n; i++)
        {'name': 'Item $i', 'qty': '$i', 'note': 'Note $i'},
    ];

void main() {
  late SHTableController controller;
  setUp(() => controller = SHTableController());
  tearDown(() => controller.dispose());

  SHTable table({
    int rows = 50,
    bool fixedHeader = true,
    bool pagination = false,
    bool expanded = true,
    bool isLoading = false,
    TextDirection direction = TextDirection.ltr,
    BoxDecoration? decoration,
  }) =>
      SHTable(
        controller: controller,
        columns: _columns,
        rows: _rows(rows),
        fixedHeader: fixedHeader,
        pagination: pagination,
        maxPageItems: 30,
        expanded: expanded,
        isLoading: isLoading,
        direction: direction,
        decoration: decoration,
      );

  Future<void> pump(WidgetTester tester, Widget body) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: body)));

  Future<double> headerShift(WidgetTester tester) async {
    final before = tester.getTopLeft(find.text('Name')).dy;
    final rowBefore = tester.getTopLeft(find.text('Item 5')).dy;
    await tester.drag(find.text('Item 5'), const Offset(0, -150));
    await tester.pump();
    expect(tester.getTopLeft(find.text('Item 5')).dy, lessThan(rowBefore));
    return tester.getTopLeft(find.text('Name')).dy - before;
  }

  testWidgets('header stays in place while rows scroll', (tester) async {
    await pump(tester, Column(children: [table()]));
    expect(await headerShift(tester), 0);
  });

  testWidgets('header scrolls away with fixedHeader: false', (tester) async {
    await pump(tester, Column(children: [table(fixedHeader: false)]));
    expect(find.text('Name'), findsOneWidget);
    await tester.drag(find.text('Item 5'), const Offset(0, -150));
    await tester.pump();
    expect(find.text('Name'), findsNothing);
  });

  testWidgets('is ignored when paginating', (tester) async {
    await pump(tester, Column(children: [table(pagination: true)]));
    expect(find.byType(DataTable), findsOneWidget);
    expect(await headerShift(tester), lessThan(0));
  });

  testWidgets('works with expanded: false in a bounded box', (tester) async {
    await pump(tester, SizedBox(height: 400, child: table(expanded: false)));
    expect(await headerShift(tester), 0);
  });

  testWidgets('falls back to a plain table in an unbounded parent',
      (tester) async {
    await pump(tester, SingleChildScrollView(child: table(expanded: false)));
    expect(tester.takeException(), isNull);
    expect(find.byType(DataTable), findsOneWidget);
    expect(find.text('Item 49'), findsOneWidget);
  });

  testWidgets('a short table keeps the same size as without a fixed header',
      (tester) async {
    final decorated = find.byWidgetPredicate(
      (w) => w is Container && w.decoration == const BoxDecoration(),
    );
    final sizes = <Rect>[];
    for (final fixed in [false, true]) {
      await pump(
        tester,
        Column(
          children: [
            table(
              rows: 2,
              fixedHeader: fixed,
              decoration: const BoxDecoration(),
            ),
          ],
        ),
      );
      sizes.add(tester.getRect(decorated));
    }
    expect(sizes[1], sizes[0]);
  });

  for (final direction in TextDirection.values) {
    for (final loading in [false, true]) {
      testWidgets(
          'header and body columns line up '
          '(${direction.name}, loading: $loading)', (tester) async {
        await pump(
          tester,
          Column(children: [table(direction: direction, isLoading: loading)]),
        );
        final tables = find.byType(Table);
        expect(tables, findsAtLeastNWidgets(3));
        final header = tester.renderObject<RenderTable>(tables.first);
        final body = tester.renderObject<RenderTable>(tables.last);
        expect(header.size.width, closeTo(body.size.width, 0.01));
        expect(header.size.width, closeTo(800, 0.01));
        for (var col = 0; col < header.columns; col++) {
          double left(RenderTable t) => t
              .row(0)
              .elementAt(col)
              .localToGlobal(Offset.zero)
              .dx;
          double width(RenderTable t) => t.row(0).elementAt(col).size.width;
          expect(left(header), closeTo(left(body), 0.01));
          expect(width(header), closeTo(width(body), 0.01));
        }
        expect(
          find.byType(Shimmer),
          loading ? findsWidgets : findsNothing,
        );
      });
    }
  }

  testWidgets('header text does not move when loading starts', (tester) async {
    await pump(tester, Column(children: [table()]));
    final name = tester.getRect(find.text('Name'));
    final qty = tester.getRect(find.text('Qty'));
    await pump(tester, Column(children: [table(isLoading: true)]));
    expect(tester.getRect(find.text('Name')), name);
    expect(tester.getRect(find.text('Qty')), qty);
  });

  testWidgets('sorting and select-all work from the fixed header',
      (tester) async {
    await pump(tester, Column(children: [table()]));
    await tester.drag(find.text('Item 5'), const Offset(0, -150));
    await tester.pump();

    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    expect(controller.sortColumnId, 'name');

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(controller.selectedCount, 50);
  });
}
