// Renders the README screenshots into ../doc/screenshots:
//
//   cd example && flutter test --update-goldens test/screenshots_test.dart
//
// Without --update-goldens this is skipped: images differ between platforms.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shtable_example/main.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
    );
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  // `flutter test` sets FLUTTER_ROOT; Roboto and the icons ship with the SDK.
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  await _loadFont('Roboto', [
    '$fonts/roboto-regular.ttf',
    '$fonts/roboto-medium.ttf',
    '$fonts/roboto-bold.ttf',
  ]);
  await _loadFont('MaterialIcons', ['$fonts/materialicons-regular.otf']);
  await _loadFont('NotoSansArabic', [
    'fonts/NotoSansArabic-Regular.ttf',
    'fonts/NotoSansArabic-Bold.ttf',
  ]);
}

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1800, 1300);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ShTableExampleApp());
  await tester.pumpAndSettle();
}

Future<void> _capture(String name) => expectLater(
      find.byType(ShTableExampleApp),
      matchesGoldenFile('../../doc/screenshots/$name.png'),
    );

void main() {
  testWidgets(
    'capture screenshots',
    (tester) async {
      // Real shadows instead of the black test placeholders.
      debugDisableShadows = false;
      await _loadFonts();
      await _pumpApp(tester);

      // Light: sorted by price, with two rows selected.
      await tester.tap(find.text('Price'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).at(2));
      await tester.tap(find.byType(Checkbox).at(4));
      await tester.pumpAndSettle();
      await _capture('overview');

      await tester.tap(find.byTooltip('English / العربية'));
      await tester.pumpAndSettle();
      await _capture('rtl-arabic');

      await tester.tap(find.byTooltip('English / العربية'));
      await tester.tap(find.byTooltip('Light / dark'));
      await tester.pumpAndSettle();
      await _capture('dark');

      await tester.tap(find.byTooltip('Light / dark'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Simulate loading'));
      await tester.pump(const Duration(milliseconds: 400));
      await _capture('loading');
      await tester.pump(const Duration(seconds: 3));

      debugDisableShadows = true;
    },
    skip: !autoUpdateGoldenFiles,
  );
}
