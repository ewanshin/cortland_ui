import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cortland_ui/cortland_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(Widget child, {bool dark = false}) => CortlandTheme(
  data: dark
      ? CortlandThemeData.dark(metrics: CortlandMetrics.touch)
      : CortlandThemeData.light(metrics: CortlandMetrics.desktop),
  child: CupertinoApp(
    home: CortlandSurface(child: Center(child: child)),
  ),
);

/// A table whose even rows are folders, and which writes down what it is asked.
class Table extends StatefulWidget {
  const Table({super.key, this.rows = 100, this.width = 400, required this.log});

  final int rows;
  final double width;
  final List<String> log;

  @override
  State<Table> createState() => _TableState();
}

class _TableState extends State<Table> {
  int? selected;
  final open = <int>{};

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    height: 26 + 30 * 10,
    child: CortlandTable(
      autofocus: true,
      semanticLabel: 'Files',
      columns: const [
        CortlandTableColumn(label: 'Name', width: 150, expands: true),
        CortlandTableColumn(label: 'Size', width: 100, alignment: AlignmentDirectional.centerEnd),
      ],
      rowCount: widget.rows,
      rowLabel: (row) => 'Row $row',
      cellBuilder: (context, row, column) => Text(column == 0 ? 'n$row' : 's$row'),
      isOpen: (row) => row.isEven ? open.contains(row) : null,
      depthOf: (row) => row.isEven ? 0 : 1,
      selected: selected,
      onSelected: (row) => setState(() => selected = row),
      onPressed: (row) => widget.log.add('press $row'),
      onToggle: (row) => setState(() => open.remove(row) || open.add(row)),
      onMenu: (row, position) => widget.log.add('menu $row'),
    ),
  );
}

void main() {
  group('table', () {
    late List<String> log;
    setUp(() => log = []);
    _TableState state(WidgetTester tester) => tester.state(find.byType(Table));

    testWidgets('builds only the rows that can be seen', (tester) async {
      await tester.pumpWidget(app(Table(rows: 100000, log: log)));
      expect(find.text('n0'), findsOneWidget);
      expect(find.text('n99999'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      expect(find.text('n99999'), findsOneWidget);
      expect(state(tester).selected, 99999);
    });

    testWidgets('is used with the keyboard', (tester) async {
      await tester.pumpWidget(app(Table(log: log)));
      Future<int?> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        return state(tester).selected;
      }

      expect(await press(LogicalKeyboardKey.arrowDown), 0);
      expect(await press(LogicalKeyboardKey.arrowUp), 0);
      expect(await press(LogicalKeyboardKey.pageDown), 9);
      expect(await press(LogicalKeyboardKey.pageUp), 0);
      await press(LogicalKeyboardKey.arrowRight);
      expect(state(tester).open, {0});
      expect(await press(LogicalKeyboardKey.arrowDown), 1);
      expect(await press(LogicalKeyboardKey.arrowLeft), 0);
      await press(LogicalKeyboardKey.arrowLeft);
      expect(state(tester).open, isEmpty);
      await press(LogicalKeyboardKey.enter);
      await press(LogicalKeyboardKey.contextMenu);
      expect(log, ['press 0', 'menu 0']);
    });

    testWidgets('selects a row by a click, and asks for a menu by the right button', (tester) async {
      await tester.pumpWidget(app(Table(log: log)));
      await tester.tap(find.text('n3'));
      expect(state(tester).selected, 3);
      await tester.tap(find.text('n4'), buttons: kSecondaryButton);
      expect(state(tester).selected, 4);
      expect(log, ['press 3', 'menu 4']);
    });

    testWidgets('gives the room to the column that expands, and scrolls where there is too little', (tester) async {
      await tester.pumpWidget(app(Table(log: log)));
      final table = tester.getRect(find.byType(CortlandTable));
      expect(tester.getRect(find.text('s0')).right, table.right - 12);
      await tester.pumpWidget(app(Table(width: 200, log: log)));
      expect(tester.getRect(find.text('s0')).right, greaterThan(tester.getRect(find.byType(CortlandTable)).right));
      expect(tester.takeException(), isNull);
    });

    testWidgets('tells a screen reader about its rows', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(app(Table(log: log), dark: true));
      await tester.tap(find.text('n0'));
      await tester.pump();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Row 0')),
        isSemantics(label: 'Row 0', isSelected: true, hasExpandedState: true, isExpanded: false, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('can be empty', (tester) async {
      await tester.pumpWidget(app(Table(rows: 0, log: log)));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(state(tester).selected, isNull);
    });
  });

  group('menu', () {
    Future<List<String?>> open(WidgetTester tester, {Offset position = const Offset(100, 100)}) async {
      final results = <String?>[];
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => CortlandButton(
              onPressed: () async => results.add(
                await showCortlandMenu(
                  context: context,
                  position: position,
                  items: const [
                    CortlandMenuItem(value: 'a', label: 'First'),
                    CortlandMenuItem(value: 'b', label: 'Second', enabled: false),
                    CortlandMenuDivider(),
                    CortlandMenuItem(value: 'c', label: 'Third', destructive: true),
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
      return results;
    }

    testWidgets('gives the clicked item, and not a disabled one', (tester) async {
      final results = await open(tester);
      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();
      expect(results, isEmpty);
      await tester.tap(find.text('Third'));
      await tester.pumpAndSettle();
      expect(results, ['c']);
    });

    testWidgets('steps over what cannot be picked with the keys', (tester) async {
      final results = await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(results, ['c']);
    });

    testWidgets('closes with null by Esc and by a click outside', (tester) async {
      var results = await open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(results, [null]);
      results = await open(tester);
      await tester.tapAt(const Offset(700, 500));
      await tester.pumpAndSettle();
      expect(results, [null]);
    });

    testWidgets('stays in the window', (tester) async {
      await open(tester, position: const Offset(795, 595));
      final last = tester.getRect(find.text('Third'));
      expect(last.right, lessThan(795));
      expect(last.bottom, lessThan(595));
    });
  });
}
