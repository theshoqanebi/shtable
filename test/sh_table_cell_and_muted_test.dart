import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtable/shtable.dart';

Widget _dot(String value, Map<String, String> row) =>
    Icon(Icons.circle, key: ValueKey('dot-$value'));

void main() {
  const columns = [
    SHColumn(id: 'name', title: 'Name', weight: 2),
    SHColumn(id: 'state', title: 'State', weight: 1, cellBuilder: _dot),
  ];
  const rows = [
    {'name': 'alpha', 'state': 'on'},
    {'name': 'beta', 'state': 'off'},
  ];

  Future<void> pump(WidgetTester tester, {bool selectable = true}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SHTable(
                  controller: SHTableController(),
                  columns: columns,
                  rows: rows,
                  selectable: selectable,
                  rowIndicatorBuilder: (row) => row['state'] == 'off'
                      ? const Icon(Icons.pause, key: ValueKey('mark'), size: 12)
                      : null,
                  theme: const SHTableTheme(mutedTextColor: Colors.pink),
                  isRowMuted: (row) => row['state'] == 'off',
                ),
              ],
            ),
          ),
        ),
      );

  Color? textColor(WidgetTester tester, String text) => tester
      .widget<SelectableText>(find.widgetWithText(SelectableText, text))
      .style
      ?.color;

  testWidgets('cellBuilder replaces the cell text', (tester) async {
    await pump(tester);

    expect(find.byKey(const ValueKey('dot-on')), findsOneWidget);
    expect(find.byKey(const ValueKey('dot-off')), findsOneWidget);
    expect(find.text('on'), findsNothing);
  });

  testWidgets('rowIndicatorBuilder marks only the rows it returns for,',
      (tester) async {
    await pump(tester);

    expect(find.byKey(const ValueKey('mark')), findsOneWidget);
    expect(find.byType(Checkbox), findsAtLeastNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('no indicator without a selection column', (tester) async {
    await pump(tester, selectable: false);

    expect(find.byKey(const ValueKey('mark')), findsNothing);
  });

  testWidgets('muted rows fade text and custom cells', (tester) async {
    await pump(tester);

    expect(textColor(tester, 'beta'), Colors.pink);
    expect(textColor(tester, 'alpha'), SHTableTheme.light.rowTextColor);

    Finder faded(String key) => find.ancestor(
          of: find.byKey(ValueKey(key)),
          matching: find.byWidgetPredicate(
            (w) => w is Opacity && w.opacity == 0.5,
          ),
        );
    expect(faded('dot-off'), findsOneWidget);
    expect(faded('dot-on'), findsNothing);
  });
}
