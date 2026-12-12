import 'package:flutter/rendering.dart' show RenderTable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shtable/shtable.dart';
import 'package:shtable/src/widgets/column_resize_handle.dart';

const _columns = [
  SHColumn(id: 'a', title: 'A', weight: 2, sortable: true),
  SHColumn(id: 'secret', title: 'Secret', weight: 3, hidden: true),
  SHColumn(id: 'b', title: 'B', weight: 2, sortable: true),
  SHColumn(id: 'c', title: 'C', weight: 2),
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
    bool resizable = true,
    bool pagination = false,
    bool fixedHeader = true,
    TextDirection direction = TextDirection.ltr,
    int rows = 60,
    String text = 'x',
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
                      {'a': 'a$i', 'b': text, 'c': 'c$i'},
                  ],
                  resizableColumns: resizable,
                  pagination: pagination,
                  fixedHeader: fixedHeader,
                  direction: direction,
                  scrollController: scroll,
                ),
              ],
            ),
          ),
        ),
      );

  /// Widths and left edges of the cells in a table's first row.
  List<Rect> cells(WidgetTester tester, Finder table) => [
        for (final box in tester.renderObject<RenderTable>(table).row(0))
          box.localToGlobal(Offset.zero) & box.size,
      ];

  final handles = find.byType(ColumnResizeHandle);

  testWidgets('no handles by default', (tester) async {
    await pump(tester, resizable: false);
    expect(handles, findsNothing);
  });

  for (final direction in TextDirection.values) {
    for (final (pagination, fixedHeader) in [
      (false, true),
      (false, false),
      (true, true),
    ]) {
      testWidgets(
          'dragging resizes two neighbours (${direction.name}, '
          'pagination: $pagination, fixedHeader: $fixedHeader)',
          (tester) async {
        await pump(
          tester,
          direction: direction,
          pagination: pagination,
          fixedHeader: fixedHeader,
        );
        expect(handles, findsNWidgets(2));
        final tables = find.byType(Table);
        final before = cells(tester, tables.first);

        // Cells: checkbox, index, a, b, c. The handles sit on a|b and b|c.
        final rtl = direction == TextDirection.rtl;
        for (var i = 0; i < 2; i++) {
          final edge = rtl ? before[i + 2].left : before[i + 2].right;
          expect(tester.getCenter(handles.at(i)).dx, closeTo(edge, 0.01));
        }

        await tester.drag(handles.first, Offset(rtl ? -40 : 40, 0));
        await tester.pumpAndSettle();

        final after = cells(tester, tables.first);
        expect(after[2].width, closeTo(before[2].width + 40, 0.01));
        expect(after[3].width, closeTo(before[3].width - 40, 0.01));
        for (final i in [0, 1, 4]) {
          expect(after[i].width, closeTo(before[i].width, 0.01));
        }
        // Rows follow the header, and the handle follows the edge.
        final row = cells(tester, tables.last);
        for (var i = 0; i < 5; i++) {
          expect(row[i].left, closeTo(after[i].left, 0.01));
          expect(row[i].width, closeTo(after[i].width, 0.01));
        }
        expect(
          tester.getCenter(handles.first).dx,
          closeTo(rtl ? after[2].left : after[2].right, 0.01),
        );
        expect(controller.hasSort, isFalse);
      });
    }
  }

  testWidgets('columns stop at a minimum width', (tester) async {
    await pump(tester);
    await tester.drag(handles.first, const Offset(2000, 0));
    await tester.pumpAndSettle();
    var widths = cells(tester, find.byType(Table).first);
    expect(widths[3].width, closeTo(48 + 12, 0.01)); // plus column spacing
    await tester.drag(handles.first, const Offset(-2000, 0));
    await tester.pumpAndSettle();
    widths = cells(tester, find.byType(Table).first);
    expect(widths[2].width, closeTo(48 + 12, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('clicking a handle does not sort, the header still does',
      (tester) async {
    await pump(tester);
    await tester.tap(handles.first);
    await tester.pumpAndSettle();
    expect(controller.hasSort, isFalse);
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(controller.sortColumnId, 'a');
  });

  testWidgets('sizes can be saved, restored and reset', (tester) async {
    await pump(tester);
    final original = cells(tester, find.byType(Table).first);
    await tester.drag(handles.last, const Offset(30, 0));
    await tester.pumpAndSettle();
    final resized = cells(tester, find.byType(Table).first);
    final saved = controller.columnWeights;
    expect(saved.keys, unorderedEquals(['b', 'c']));

    controller.resetColumnWeights();
    await tester.pumpAndSettle();
    expect(cells(tester, find.byType(Table).first), original);

    controller.setColumnWeights(saved);
    await tester.pumpAndSettle();
    expect(cells(tester, find.byType(Table).first), resized);
  });

  testWidgets('row heights are right after a resize changes wrapping',
      (tester) async {
    Future<double> length() async {
      await tester.pumpAndSettle();
      return scroll.position.maxScrollExtent;
    }

    await pump(tester, text: 'some words that fit on a few lines only');
    final before = await length();
    await tester.drag(handles.first, const Offset(90, 0));
    final after = await length();
    expect(after, greaterThan(before));

    // A table that starts out with these sizes agrees.
    await tester.pumpWidget(const SizedBox());
    await pump(tester, text: 'some words that fit on a few lines only');
    expect(await length(), closeTo(after, 0.01));
  });

  testWidgets('removing the table during a drag is safe', (tester) async {
    await pump(tester);
    final gesture = await tester.startGesture(tester.getCenter(handles.first));
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
