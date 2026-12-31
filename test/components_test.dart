import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cortland_ui/cortland_ui.dart';

Widget app(Widget child, {CortlandThemeData? theme}) => CortlandTheme(
  data: theme ?? CortlandThemeData.light(metrics: CortlandMetrics.desktop),
  child: CupertinoApp(
    home: CortlandSurface(child: Center(child: child)),
  ),
);

/// A combo box that keeps its own value.
class ComboHost extends StatefulWidget {
  const ComboHost({super.key, required this.items, this.initial, this.alignment = Alignment.center});
  final List<String> items;
  final String? initial;
  final Alignment alignment;
  @override
  State<ComboHost> createState() => ComboHostState();
}

class ComboHostState extends State<ComboHost> {
  late String? value = widget.initial;
  int changes = 0;
  @override
  Widget build(BuildContext context) => Align(
    alignment: widget.alignment,
    child: CortlandComboBox<String>(
      value: value,
      placeholder: 'Choose',
      items: widget.items,
      itemLabel: (item) => item,
      onChanged: (next) => setState(() {
        value = next;
        changes++;
      }),
    ),
  );
}

ComboHostState host(WidgetTester tester) => tester.state(find.byType(ComboHost));
Finder get combo => find.byType(CortlandComboBox<String>);
bool isOpen(WidgetTester tester) => Navigator.of(tester.element(combo)).canPop();

void main() {
  group('button', () {
    testWidgets('is pressed by click, Enter and Space', (tester) async {
      var count = 0;
      await tester.pumpWidget(
        app(CortlandButton(autofocus: true, onPressed: () => count++, child: const Text('Save'))),
      );
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(count, 3);
    });

    testWidgets('small is smaller and still works', (tester) async {
      var count = 0;
      Widget button({required bool small}) =>
          app(CortlandButton(small: small, onPressed: () => count++, child: const Text('Save')));
      await tester.pumpWidget(button(small: false));
      final standard = tester.getSize(find.byType(CortlandButton));
      await tester.pumpWidget(button(small: true));
      final small = tester.getSize(find.byType(CortlandButton));
      await tester.tap(find.text('Save'));
      expect((standard.height, small.height), (26, 22));
      expect(small.width, lessThan(standard.width));
      expect(count, 1);
    });

    testWidgets('is announced as disabled without onPressed', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(app(const CortlandButton(onPressed: null, child: Text('Save'))));
      expect(
        tester.getSemantics(find.byType(CortlandButton)),
        isSemantics(label: 'Save', isButton: true, hasEnabledState: true, isEnabled: false),
      );
      handle.dispose();
    });
  });

  testWidgets('switch reports the opposite value, and nothing when disabled', (tester) async {
    final values = <bool>[];
    await tester.pumpWidget(app(CortlandSwitch(value: true, onChanged: values.add)));
    await tester.tap(find.byType(CortlandSwitch));
    await tester.pumpWidget(app(const CortlandSwitch(value: true, onChanged: null)));
    await tester.tap(find.byType(CortlandSwitch), warnIfMissed: false);
    expect(values, [false]);
  });

  group('Combo boxes', () {
    const items = ['Apple', 'Banana', 'Blueberry', 'Cherry'];

    testWidgets('picks by click', (tester) async {
      await tester.pumpWidget(app(const ComboHost(items: items, initial: 'Apple')));
      await tester.tap(combo);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cherry').last);
      await tester.pumpAndSettle();
      expect(host(tester).value, 'Cherry');
      expect(isOpen(tester), isFalse);
    });

    testWidgets('opens and picks by keyboard', (tester) async {
      await tester.pumpWidget(app(const ComboHost(items: items, initial: 'Apple')));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(isOpen(tester), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(host(tester).value, 'Banana');
      // Focus returns after closing, so it can open again.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(isOpen(tester), isTrue);
    });

    testWidgets('finds an item by typing', (tester) async {
      await tester.pumpWidget(app(const ComboHost(items: items, initial: 'Apple')));
      await tester.tap(combo);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB, character: 'b');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL, character: 'l');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(host(tester).value, 'Blueberry');
    });

    testWidgets('shows section headings that are not picked, and indents their items', (tester) async {
      String? value = 'Savings';
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => CortlandComboBox<String>(
              value: value,
              items: const ['Wallet', 'Checking', 'Savings', 'Card'],
              itemLabel: (item) => item,
              itemSection: (item) => switch (item) {
                'Checking' || 'Savings' => 'Bank',
                _ => null,
              },
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(CortlandComboBox<String>));
      await tester.pumpAndSettle();
      // One heading over both bank items; it opens with the current item over the button.
      expect(find.text('Bank'), findsOneWidget);
      expect(tester.getSemantics(find.text('Bank')), isSemantics(label: 'Bank', isHeader: true));
      final button = tester.getCenter(find.byType(CortlandComboBox<String>));
      expect(tester.getCenter(find.text('Savings').last).dy, closeTo(button.dy, 1));
      expect(tester.getTopLeft(find.text('Checking')).dx, greaterThan(tester.getTopLeft(find.text('Wallet')).dx));
      expect(tester.getTopLeft(find.text('Card')).dx, tester.getTopLeft(find.text('Wallet')).dx);
      // The heading is not an item: clicking it keeps the menu open.
      await tester.tap(find.text('Bank'));
      await tester.pumpAndSettle();
      expect(find.text('Bank'), findsOneWidget);
      // The arrow keys go from item to item.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(value, 'Wallet');
      expect(find.text('Bank'), findsNothing);
      handle.dispose();
    });

    testWidgets('Esc and an outside click close it without a change', (tester) async {
      await tester.pumpWidget(app(const ComboHost(items: items, initial: 'Apple')));
      await tester.tap(combo);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(isOpen(tester), isFalse);
      await tester.tap(combo);
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(isOpen(tester), isFalse);
      expect(host(tester).changes, 0);
    });

    testWidgets('picking the current item reports it again, like a dropdown button', (tester) async {
      await tester.pumpWidget(app(const ComboHost(items: items, initial: 'Banana')));
      await tester.tap(combo);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Banana').last);
      await tester.pumpAndSettle();
      expect(host(tester).changes, 1);
      expect(host(tester).value, 'Banana');
    });

    testWidgets('opens with the current item over the button text', (tester) async {
      await tester.pumpWidget(app(const ComboHost(items: items, initial: 'Banana')));
      final before = tester.getTopLeft(find.text('Banana'));
      await tester.tap(combo);
      await tester.pumpAndSettle();
      final after = tester.getTopLeft(find.text('Banana').last);
      expect((after - before).distance, lessThan(1.5));
    });

    testWidgets('keeps a long menu on screen with the current item visible', (tester) async {
      final many = [for (var i = 0; i < 100; i++) 'Item $i'];
      await tester.pumpWidget(app(ComboHost(items: many, initial: 'Item 90', alignment: Alignment.bottomRight)));
      await tester.tap(combo);
      await tester.pumpAndSettle();
      final screen = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
      final menu = tester.getRect(find.byType(SingleChildScrollView).last);
      expect(screen.contains(menu.topLeft) && screen.contains(menu.bottomRight), isTrue);
      final row = tester.getRect(find.text('Item 90').last);
      expect(menu.contains(row.topLeft) && menu.contains(row.bottomRight), isTrue);
    });

    testWidgets('closes when the window is resized', (tester) async {
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(const ComboHost(items: items, initial: 'Apple')));
      await tester.tap(combo);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1500, 1200);
      await tester.pumpAndSettle();
      expect(isOpen(tester), isFalse);
    });

    testWidgets('shows the placeholder for a value not in the items', (tester) async {
      await tester.pumpWidget(app(const ComboHost(items: items)));
      expect(find.text('Choose').hitTestable(), findsOneWidget);
    });
  });

  testWidgets('search field is cleared by Esc and the clear button', (tester) async {
    final changes = <String>[];
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 200,
          child: CortlandSearchField(clearLabel: 'Clear', onChanged: changes.add),
        ),
      ),
    );
    await tester.enterText(find.byType(CortlandSearchField), '한글');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.enterText(find.byType(CortlandSearchField), 'abc');
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Clear'));
    await tester.pump();
    expect(changes, ['한글', '', 'abc', '']);
  });

  testWidgets('nothing overflows at double text size', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(800, 600), textScaler: TextScaler.linear(2)),
        child: app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CortlandButton(onPressed: () {}, child: const Text('Save')),
              const SizedBox(
                height: 50,
                child: ComboHost(items: ['A', 'B'], initial: 'A'),
              ),
              CortlandListTile(title: const Text('Title'), subtitle: const Text('Subtitle'), onTap: () {}),
            ],
          ),
        ),
      ),
    );
    await tester.tap(combo);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('light accents get dark text', () {
    expect(CortlandThemeData.light(accent: const Color(0xFFFFD60A)).onAccent, const Color(0xFF1D1D1F));
    expect(CortlandThemeData.light().onAccent, const Color(0xFFFFFFFF));
  });
}
