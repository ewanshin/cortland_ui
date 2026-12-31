import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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
  setUpAll(loadFonts);

  for (final page in SamplePage.values) {
    for (final dark in [false, true]) {
      testWidgets('${page.name} ${dark ? 'dark' : 'light'}', (tester) async {
        // Tests run as Android by default, so the font is Pretendard.
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1000, 760);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          RepaintBoundary(
            key: const ValueKey('shot'),
            child: SampleApp(key: UniqueKey(), page: page, dark: dark),
          ),
        );
        await tester.pumpAndSettle();
        final name = '${page.name}_${dark ? 'dark' : 'light'}';
        await shoot(tester, name);
        if (page == SamplePage.catalog) {
          await tester.tap(find.byType(CortlandComboBox<int>).first);
          await tester.pumpAndSettle();
          await shoot(tester, '${name}_combo');
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
        // Nothing overflows with touch sizes in a small window.
        await tester.tap(find.byType(CortlandSwitch).first);
        await tester.pumpAndSettle();
        await shoot(tester, '${name}_touch');
        tester.view.physicalSize = const Size(760, 560);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
