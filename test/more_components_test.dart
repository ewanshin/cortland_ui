import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cortland_ui/cortland_ui.dart';
import 'package:cortland_ui/src/contrast.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(Widget child) => CortlandTheme(
  data: CortlandThemeData.light(metrics: CortlandMetrics.desktop),
  child: CupertinoApp(
    home: CortlandSurface(child: Center(child: child)),
  ),
);

void main() {
  group('checkbox', () {
    testWidgets('reports the opposite, and true from the mixed state', (tester) async {
      final values = <bool>[];
      for (final value in [true, false, null]) {
        await tester.pumpWidget(app(CortlandCheckbox(value: value, onChanged: values.add, child: const Text('Label'))));
        await tester.tap(find.text('Label'));
      }
      expect(values, [false, true, true]);
    });

    testWidgets('is announced with its label and state', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(app(const CortlandCheckbox(value: null, onChanged: null, child: Text('All'))));
      expect(
        tester.getSemantics(find.byType(CortlandCheckbox)),
        isSemantics(label: 'All', isCheckStateMixed: true, hasEnabledState: true, isEnabled: false),
      );
      handle.dispose();
    });
  });

  group('segmented control', () {
    Widget control(List<String> changes, {String? value = 'B', bool enabled = true}) =>
        CortlandSegmentedControl<String>(
          value: value,
          items: const ['A', 'B', 'Longer'],
          itemLabel: (item) => item,
          onChanged: enabled ? changes.add : null,
        );

    testWidgets('picks by click and arrow keys, and ignores the current item', (tester) async {
      final changes = <String>[];
      await tester.pumpWidget(app(control(changes)));
      await tester.tap(find.text('B'));
      await tester.tap(find.text('A'));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(changes, ['A', 'Longer', 'A']);
    });

    testWidgets('gives segments the keys it is given', (tester) async {
      final changes = <String>[];
      await tester.pumpWidget(
        app(
          CortlandSegmentedControl<String>(
            value: 'A',
            items: const ['A', 'B'],
            itemLabel: (item) => item,
            itemKey: (item) => Key('seg_$item'),
            onChanged: changes.add,
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('seg_B')));
      expect(changes, ['B']);
    });

    testWidgets('does nothing when disabled', (tester) async {
      final changes = <String>[];
      await tester.pumpWidget(app(control(changes, enabled: false)));
      await tester.tap(find.text('A'));
      expect(changes, isEmpty);
    });

    testWidgets('the picked segment stands out from the track, and its label stays readable', (tester) async {
      for (final theme in [CortlandThemeData.light(), CortlandThemeData.dark()]) {
        await tester.pumpWidget(
          CortlandTheme(
            data: theme,
            child: CupertinoApp(
              home: CortlandSurface(
                child: Center(child: control([], value: 'A')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final picked = tester.widget<AnimatedContainer>(
          find.ancestor(of: find.text('A'), matching: find.byType(AnimatedContainer)),
        );
        final fill = (picked.decoration! as BoxDecoration).color!;
        final track = Color.alphaBlend(theme.selection, theme.content);
        // Light mode also has a white segment with a shadow, dark mode only the color.
        final needed = theme.brightness == Brightness.dark ? 1.6 : 1.2;
        expect(contrastRatio(fill, track), greaterThan(needed), reason: '${theme.brightness}');
        expect(contrastRatio(fill, theme.text), greaterThan(4.5), reason: '${theme.brightness}');
      }
    });

    testWidgets('has equal segments, in its own width and in a given one', (tester) async {
      double gap(String a, String b) => tester.getCenter(find.text(b)).dx - tester.getCenter(find.text(a)).dx;
      await tester.pumpWidget(app(control([])));
      expect(gap('A', 'B'), closeTo(gap('B', 'Longer'), 0.01));
      expect(tester.getSize(find.byType(CortlandSegmentedControl<String>)).width, lessThan(400));
      await tester.pumpWidget(app(SizedBox(width: 304, child: control([]))));
      expect(gap('A', 'B'), closeTo(100, 0.01));
    });
  });

  testWidgets('progress bar announces known progress and moves for unknown', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app(const CortlandProgressBar(value: 0.456, semanticLabel: 'Encoding')));
    expect(tester.getSemantics(find.byType(CortlandProgressBar)), isSemantics(label: 'Encoding', value: '46%'));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(app(const CortlandProgressBar()));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpWidget(app(const CortlandProgressBar(value: 1)));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    handle.dispose();
  });

  testWidgets('tooltip appears after a rest, inside the window, and leaves with the pointer', (tester) async {
    await tester.pumpWidget(
      app(
        const Align(
          alignment: Alignment.bottomRight,
          child: CortlandTooltip(message: 'Some help text', child: SizedBox(width: 20, height: 20)),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(CortlandTooltip)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Some help text'), findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    final box = tester.getRect(find.text('Some help text'));
    expect(box.right <= 800 && box.bottom <= 600, isTrue);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.text('Some help text'), findsNothing);
  });

  group('dialog', () {
    late Object? result;
    Future<void> open(WidgetTester tester, {bool dismissible = true}) async {
      result = 'open';
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => CortlandButton(
              onPressed: () async => result = await showCortlandDialog<String>(
                context: context,
                dismissible: dismissible,
                builder: (context) => CortlandDialog(
                  title: const Text('Sure?'),
                  actions: [
                    CortlandButton(onPressed: () => Navigator.pop(context, 'no'), child: const Text('No')),
                    CortlandButton.primary(
                      autofocus: true,
                      onPressed: () => Navigator.pop(context, 'yes'),
                      child: const Text('Yes'),
                    ),
                  ],
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Sure?'), findsOneWidget);
    }

    testWidgets('returns the pressed answer', (tester) async {
      await open(tester);
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(result, 'no');
    });

    testWidgets('Enter presses the autofocused button', (tester) async {
      await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(result, 'yes');
    });

    testWidgets('Esc cancels, a click outside does not', (tester) async {
      await open(tester);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(result, 'open');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(result, isNull);
    });

    testWidgets('Esc does nothing when not dismissible', (tester) async {
      await open(tester, dismissible: false);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(result, 'open');
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(result, 'yes');
    });
  });

  testWidgets('a tall sheet scrolls, keeps its buttons visible and closes by Esc without focus inside', (tester) async {
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => CortlandButton(
            onPressed: () => showCortlandSheet<void>(
              context: context,
              builder: (context) => CortlandSheet(
                title: const Text('Title'),
                actions: [CortlandButton(onPressed: () {}, child: const Text('Done'))],
                child: const SizedBox(height: 2000),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('Done')).bottom, lessThan(600));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsNothing);
  });

  testWidgets('the bottom of a sidebar stays while the rest scrolls', (tester) async {
    var taps = 0;
    CortlandSidebarItem item(String label) => CortlandSidebarItem(label: label, selected: false, onTap: () => taps++);
    await tester.pumpWidget(
      app(CortlandSidebar(bottom: [item('Settings')], children: [for (var i = 0; i < 60; i++) item('Item $i')])),
    );
    final at = tester.getRect(find.text('Settings'));
    expect(at.bottom, lessThan(600));
    await tester.drag(find.text('Item 3'), const Offset(0, -400), kind: PointerDeviceKind.touch);
    await tester.pumpAndSettle();
    expect(find.text('Item 0'), findsNothing);
    expect(tester.getRect(find.text('Settings')), at);
    await tester.tap(find.text('Settings'));
    expect(taps, 1);
  });
}
