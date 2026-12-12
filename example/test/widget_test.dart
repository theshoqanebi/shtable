// A smoke test of the example's modes. Named `widget_test.dart` so that
// `flutter create .` keeps it instead of adding its own template.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtable_example/main.dart';

void main() {
  testWidgets('the example runs through its modes', (tester) async {
    tester.view.physicalSize = const Size(900, 650);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ShTableExampleApp());

    for (final tooltip in ['English / العربية', 'Light / dark']) {
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsOneWidget);

    await tester.tap(find.byTooltip('Simulate loading'));
    await tester.pump();
    // Let the button finish animating out; loading is still running.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
  });
}
