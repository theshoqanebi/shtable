import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shtable/shtable.dart';

const _columns = [
  SHColumn(id: 'name', title: 'Name', weight: 3, sortable: true),
  SHColumn(id: 'price', title: 'Price', weight: 1, priceFormat: true),
  SHColumn(id: 'note', title: 'Note', weight: 2),
];

const _notes = [
  'short',
  'a note that is long enough to wrap over a good number of lines here',
  'ملاحظة طويلة بما يكفي لتلتف على عدة أسطر داخل هذا العمود الضيق',
  'two\nlines\nthree\nfour',
  '',
];

List<Map<String, String>> _rows(int n) => [
      for (var i = 0; i < n; i++)
        {
          'name': 'Item $i',
          'price': '${i * 1234567}',
          'note': _notes[i % _notes.length],
        },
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

  Widget app(Widget body, {double textScale = 1, ThemeData? theme}) =>
      MaterialApp(
        theme: theme,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(body: body),
          ),
        ),
      );

  /// Full content height when one plain DataTable lays out every row.
  Future<double> realHeight(
    WidgetTester tester,
    Widget Function(Widget) wrap,
    SHTable table,
  ) async {
    await tester.pumpWidget(wrap(SingleChildScrollView(child: table)));
    return tester.getSize(find.byType(DataTable)).height;
  }

  final cases = <String, (double, ThemeData, bool, bool)>{
    'selectable text': (1, ThemeData(), false, true),
    'tappable rows': (1, ThemeData(), true, true),
    'large text': (2.3, ThemeData(), false, true),
    'shrink-wrapped checkboxes': (
      1,
      ThemeData(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      false,
      true,
    ),
    'no checkboxes': (1, ThemeData(), false, false),
    'custom DataTable theme': (
      1,
      ThemeData(
        dataTableTheme: const DataTableThemeData(
          dataTextStyle: TextStyle(fontSize: 22, letterSpacing: 1),
          headingRowHeight: 90,
        ),
      ),
      false,
      true,
    ),
  };
  cases.forEach((name, config) {
    testWidgets('computed heights match real layout: $name', (tester) async {
      final (scale, theme, tappable, selectable) = config;
      SHTable table() => SHTable(
            controller: controller,
            columns: _columns,
            rows: _rows(120),
            fixedHeader: false,
            selectable: selectable,
            scrollController: scroll,
            onRowTap: tappable ? (_, __) {} : null,
            expanded: false,
          );
      Widget wrap(Widget child) => app(child, textScale: scale, theme: theme);

      final real = await realHeight(tester, wrap, table());
      await tester.pumpWidget(const SizedBox());
      // One frame only, so nothing off screen has been measured.
      await tester.pumpWidget(wrap(table()));
      expect(
        scroll.position.maxScrollExtent + scroll.position.viewportDimension,
        closeTo(real, 0.5),
      );
    });
  });

  testWidgets('a long jump does not build the rows on the way',
      (tester) async {
    final built = <String>{};
    await tester.pumpWidget(
      app(
        SHTable(
          controller: controller,
          columns: [
            SHColumn(
              id: 'name',
              title: 'Name',
              weight: 1,
              cellBuilder: (value, _) {
                built.add(value);
                return Text(value);
              },
            ),
          ],
          rows: _rows(20000),
          scrollController: scroll,
          expanded: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('Item 19999'), findsOneWidget);
    expect(built.length, lessThan(100));
  });

  testWidgets('custom cells get the height they need', (tester) async {
    double heightOf(int i) => i % 7 == 3 ? 130 : 70;
    await tester.pumpWidget(
      app(
        SHTable(
          controller: controller,
          columns: [
            SHColumn(
              id: 'name',
              title: 'Name',
              weight: 1,
              cellBuilder: (value, _) => SizedBox(
                key: ValueKey(value),
                height: heightOf(int.parse(value.split(' ').last)),
              ),
            ),
          ],
          rows: _rows(500),
          scrollController: scroll,
          expanded: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    void expectRowsFit() {
      final tables = find.byType(DataTable);
      final rects = [
        for (var i = 1; i < tables.evaluate().length; i++)
          tester.getRect(tables.at(i)),
      ];
      expect(rects.length, greaterThan(3));
      for (var i = 1; i < rects.length; i++) {
        expect(rects[i].top, closeTo(rects[i - 1].bottom, 0.5));
      }
    }

    expectRowsFit();
    scroll.jumpTo(20000);
    await tester.pumpAndSettle();
    expectRowsFit();
    scroll.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expectRowsFit();
    expect(tester.takeException(), isNull);
  });

  testWidgets('heights follow rows through search, sort and width changes',
      (tester) async {
    final rows = _rows(120);
    SHTable table() => SHTable(
          controller: controller,
          columns: _columns,
          rows: rows,
          fixedHeader: false,
          scrollController: scroll,
          expanded: false,
        );
    Future<void> check(double width) async {
      Widget wrap(Widget child) => app(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: width, child: child),
            ),
          );
      await tester.pumpWidget(wrap(table()));
      await tester.pumpAndSettle();
      final lazy =
          scroll.position.maxScrollExtent + scroll.position.viewportDimension;
      final real = await realHeight(tester, wrap, table());
      expect(lazy, closeTo(real, 0.5));
      await tester.pumpWidget(wrap(table()));
    }

    await check(700);
    controller.sortBy('name', ascending: false);
    await check(700);
    controller.searchFor('1', 'name');
    await check(700);
    await check(450);
  });
}
