import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:cortland_ui/cortland_ui.dart';
import 'package:cortland_ui_example/main.dart';

/// Set the environment variable `SHOTS` to a folder to save the pages as PNG files.
final String? shots = Platform.environment['SHOTS'];

Future<void> loadFonts() async {
  for (final (family, asset) in const [
    ('packages/cortland_ui/Pretendard', 'packages/cortland_ui/fonts/PretendardVariable.ttf'),
    ('packages/cupertino_icons/CupertinoIcons', 'packages/cupertino_icons/assets/CupertinoIcons.ttf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}

/// The bar of unknown progress never stops, so [WidgetTester.pumpAndSettle] can't be used.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> shoot(WidgetTester tester, String name) async {
  if (shots == null) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$shots/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    await loadFonts();
    await initializeDateFormatting();
  });

  for (final page in SamplePage.values) {
    for (final dark in [false, true]) {
      testWidgets('${page.name} ${dark ? 'dark' : 'light'}', (tester) async {
        // Tests run as Android by default, so the font is Pretendard.
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1000, 1560);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          RepaintBoundary(
            key: const ValueKey('shot'),
            child: SampleApp(key: UniqueKey(), page: page, dark: dark),
          ),
        );
        await settle(tester);
        final name = '${page.name}_${dark ? 'dark' : 'light'}';
        await shoot(tester, name);
        if (page == SamplePage.catalog) {
          await tester.tap(find.byType(CortlandComboBox<int>).first);
          await settle(tester);
          await shoot(tester, '${name}_combo');
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await settle(tester);
          for (final button in ['Dialog…', 'Sheet…']) {
            await tester.tap(find.text(button));
            await settle(tester);
            await shoot(tester, '${name}_${button.substring(0, 5).toLowerCase()}');
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            await settle(tester);
          }
          final page = find.ancestor(of: find.text('Widgets').last, matching: find.byType(Scrollable)).first;
          await tester.scrollUntilVisible(find.text('Groups'), 300, scrollable: page);
          await settle(tester);
          await shoot(tester, '${name}_parts');
          for (final button in ['Action sheet…', 'Bottom sheet…']) {
            await tester.scrollUntilVisible(find.text(button), 300, scrollable: page);
            await tester.tap(find.text(button));
            await settle(tester);
            await shoot(tester, '${name}_${button.split(' ').first.toLowerCase()}');
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            await settle(tester);
          }
        }
        // Nothing overflows with touch sizes in a small window.
        await tester.tap(find.byType(CortlandSwitch).first);
        await settle(tester);
        await shoot(tester, '${name}_touch');
        tester.view.physicalSize = const Size(760, 560);
        await settle(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
