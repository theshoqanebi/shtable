import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtable/shtable.dart';

void main() {
  testWidgets('sortable headers do not push the table past its width',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 700,
              height: 300,
              child: Column(
                children: [
                  SHTable(
                    controller: SHTableController(),
                    columns: const [
                      SHColumn(id: 'a', title: 'A', weight: 1, sortable: true),
                      SHColumn(id: 'b', title: 'B', weight: 1, sortable: true),
                      SHColumn(id: 'c', title: 'C', weight: 1, sortable: true),
                      SHColumn(id: 'd', title: 'D', weight: 1, sortable: true),
                    ],
                    rows: const [
                      {'a': '1', 'b': '2', 'c': '3', 'd': '4'},
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // The DataTable's own size is capped by its parent even when its content
    // overflows, so check where the last column actually lands.
    final table = tester.getRect(find.byType(DataTable).first);
    expect(
        tester.getRect(find.text('4')).right, lessThanOrEqualTo(table.right));
    expect(
      tester.getCenter(find.text('4')).dx,
      lessThan(table.right - 40),
    );
  });
}
