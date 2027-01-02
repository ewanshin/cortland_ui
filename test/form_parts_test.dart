import 'package:cortland_ui/cortland_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(Widget child, {bool dark = false, CortlandMetrics metrics = CortlandMetrics.desktop}) => CortlandTheme(
  data: dark ? CortlandThemeData.dark(metrics: metrics) : CortlandThemeData.light(metrics: metrics),
  child: CupertinoApp(home: CortlandSurface(child: child)),
);

Future<BuildContext> host(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(
    app(
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox.expand();
        },
      ),
      metrics: CortlandMetrics.touch,
    ),
  );
  return context;
}

void main() {
  group('text field', () {
    testWidgets('applies input formatters, several lines, alignment and the error border', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          Center(
            child: SizedBox(
              width: 200,
              child: CortlandTextField(
                controller: controller,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLines: 3,
                textAlign: TextAlign.end,
                invalid: true,
              ),
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(CortlandTextField), '12ab3');
      expect(controller.text, '123');
      final field = tester.widget<CupertinoTextField>(find.byType(CupertinoTextField));
      expect((field.maxLines, field.textAlign), (3, TextAlign.end));
      final borders = tester
          .widgetList<DecoratedBox>(
            find.descendant(of: find.byType(CortlandTextField), matching: find.byType(DecoratedBox)),
          )
          .map((box) => (box.decoration as BoxDecoration).border)
          .whereType<Border>();
      expect(borders.map((border) => border.top.color), contains(CortlandThemeData.light().danger));
    });

    testWidgets('a read-only field reports taps and keeps its text', (tester) async {
      var taps = 0;
      final controller = TextEditingController(text: 'Fixed');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          Center(
            child: SizedBox(
              width: 200,
              child: CortlandTextField(controller: controller, readOnly: true, onTap: () => taps++),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(CortlandTextField));
      await tester.pump();
      expect(taps, 1);
      expect(controller.text, 'Fixed');
    });
  });

  group('icon button', () {
    testWidgets('is announced by its tooltip, pressed by mouse and keyboard, and disabled without a callback', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var presses = 0;
      await tester.pumpWidget(
        app(
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CortlandIconButton(
                  icon: const Icon(CupertinoIcons.trash),
                  tooltip: 'Delete',
                  onPressed: () => presses++,
                ),
                const CortlandIconButton(icon: Icon(CupertinoIcons.pencil), tooltip: 'Edit', onPressed: null),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byIcon(CupertinoIcons.trash)),
        isSemantics(
          label: '',
          tooltip: 'Delete',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      await tester.tap(find.byIcon(CupertinoIcons.trash));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.tap(find.byIcon(CupertinoIcons.pencil));
      expect(presses, 2);
      handle.dispose();
    });
  });

  group('radio', () {
    testWidgets('reports its value when pressed, by mouse or keyboard, and only if not picked', (tester) async {
      final handle = tester.ensureSemantics();
      String? picked = 'a';
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final v in ['a', 'b'])
                  CortlandRadio<String>(
                    value: v,
                    groupValue: picked,
                    onChanged: (value) => setState(() => picked = value),
                    child: Text('Option $v'),
                  ),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.text('Option a')),
        isSemantics(
          label: 'Option a',
          isChecked: true,
          hasCheckedState: true,
          isInMutuallyExclusiveGroup: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      await tester.tap(find.text('Option b'));
      await tester.pump();
      expect(picked, 'b');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(picked, 'a');
      handle.dispose();
    });

    testWidgets('does nothing when disabled', (tester) async {
      await tester.pumpWidget(
        app(const Center(child: CortlandRadio<int>(value: 1, groupValue: 0, onChanged: null, child: Text('One')))),
      );
      await tester.tap(find.text('One'));
      expect(tester.takeException(), isNull);
    });
  });

  group('chip', () {
    testWidgets('is pressed and removed separately, and announced as selected', (tester) async {
      final handle = tester.ensureSemantics();
      var presses = 0, deletes = 0;
      await tester.pumpWidget(
        app(
          Center(
            child: CortlandChip(
              label: const Text('Food'),
              selected: true,
              onPressed: () => presses++,
              onDeleted: () => deletes++,
              deleteLabel: 'Remove',
            ),
          ),
        ),
      );
      await tester.tap(find.text('Food'));
      await tester.tap(find.bySemanticsLabel('Remove'));
      expect((presses, deletes), (1, 1));
      expect(
        tester.getSemantics(find.text('Food')),
        isSemantics(
          label: 'Food',
          isButton: true,
          isSelected: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('works with the keyboard and does nothing when disabled', (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        app(
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CortlandChip(label: const Text('On'), onPressed: () => presses++),
                const CortlandChip(label: Text('Off'), onPressed: null),
              ],
            ),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.tap(find.text('Off'));
      expect(presses, 1);
    });
  });

  group('divider, group box and disclosure group', () {
    testWidgets('the group box title is a header; the divider takes its space', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const Center(
            child: SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CortlandGroupBox(title: Text('Amount'), child: Text('Body')),
                  CortlandDivider(space: 9, key: Key('line')),
                ],
              ),
            ),
          ),
        ),
      );
      expect(tester.getSemantics(find.text('Amount')), isSemantics(label: 'Amount', isHeader: true));
      expect(tester.getSize(find.byKey(const Key('line'))).height, 9);
      handle.dispose();
    });

    testWidgets('the card opens by mouse and keyboard, reports its state, and keeps its content in place', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var presses = 0;
      Widget card({required bool selected, VoidCallback? onPressed}) => app(
        Center(
          child: SizedBox(
            width: 200,
            child: CortlandCard(
              key: const Key('card'),
              selected: selected,
              onPressed: onPressed,
              child: const Text('Travel', key: Key('body')),
            ),
          ),
        ),
      );
      await tester.pumpWidget(card(selected: false, onPressed: () => presses++));
      final plain = tester.getTopLeft(find.byKey(const Key('body')));
      await tester.tap(find.text('Travel'));
      expect(presses, 1);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(presses, 2);
      expect(
        tester.getSemantics(find.byKey(const Key('card'))),
        isSemantics(label: 'Travel', isButton: true, hasSelectedState: true, isSelected: false, hasTapAction: true),
      );

      await tester.pumpWidget(card(selected: true, onPressed: () => presses++));
      expect(tester.getTopLeft(find.byKey(const Key('body'))), plain);
      expect(
        tester.getSemantics(find.byKey(const Key('card'))),
        isSemantics(label: 'Travel', isButton: true, hasSelectedState: true, isSelected: true, hasTapAction: true),
      );

      await tester.pumpWidget(card(selected: false));
      await tester.tap(find.text('Travel'));
      expect(presses, 2);
      expect(tester.getSemantics(find.byKey(const Key('card'))).flagsCollection.isButton, isFalse);
      handle.dispose();
    });

    testWidgets('the disclosure group opens and closes by mouse and keyboard, and reports it', (tester) async {
      final handle = tester.ensureSemantics();
      final changes = <bool>[];
      await tester.pumpWidget(
        app(
          Center(
            child: SizedBox(
              width: 300,
              child: CortlandDisclosureGroup(
                title: const Text('Hidden accounts'),
                trailing: const Text('3'),
                onExpansionChanged: changes.add,
                child: const Text('Old wallet'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Old wallet'), findsNothing);
      expect(
        tester.getSemantics(find.text('Hidden accounts')),
        isSemantics(
          label: 'Hidden accounts\n3',
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      await tester.tap(find.text('Hidden accounts'));
      await tester.pump();
      expect(find.text('Old wallet'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.text('Old wallet'), findsNothing);
      expect(changes, [true, false]);
      handle.dispose();
    });
  });

  group('action sheet', () {
    testWidgets('returns the picked action, skips a disabled one, and cancels with null', (tester) async {
      final context = await host(tester);
      final results = <String?>[];
      List<CortlandSheetAction<String>> actions() => const [
        CortlandSheetAction(value: 'edit', label: 'Edit', icon: Icon(CupertinoIcons.pencil)),
        CortlandSheetAction(value: 'move', label: 'Move', enabled: false),
        CortlandSheetAction(value: 'delete', label: 'Delete', destructive: true, key: Key('sheet_delete')),
      ];
      showCortlandActionSheet<String>(
        context: context,
        title: const Text('Transaction'),
        actions: actions(),
        cancelLabel: 'Cancel',
      ).then(results.add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move'));
      await tester.pumpAndSettle();
      expect(find.text('Move'), findsOneWidget);
      await tester.tap(find.byKey(const Key('sheet_delete')));
      await tester.pumpAndSettle();
      showCortlandActionSheet<String>(context: context, actions: actions(), cancelLabel: 'Cancel').then(results.add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(results, ['delete', null]);
    });

    testWidgets('fits a phone in dark mode', (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late BuildContext context;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
          dark: true,
          metrics: CortlandMetrics.touch,
        ),
      );
      showCortlandActionSheet<int>(
        context: context,
        title: const Text('Pick a long title that wraps onto a second line on a small phone'),
        message: const Text('And a message under it'),
        actions: [for (var i = 0; i < 6; i++) CortlandSheetAction(value: i, label: 'Action $i')],
        cancelLabel: 'Cancel',
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('autocomplete', () {
    const fruits = ['Apple', 'Apricot', 'Banana'];

    Widget field(List<String> picks) => app(
      Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 240,
          child: CortlandAutocomplete<String>(
            placeholder: 'Fruit',
            optionsBuilder: (value) => value.text.isEmpty
                ? const []
                : fruits.where((f) => f.toLowerCase().startsWith(value.text.toLowerCase())),
            onSelected: picks.add,
          ),
        ),
      ),
    );

    testWidgets('suggests matches below the field and picks one with a tap', (tester) async {
      final picks = <String>[];
      await tester.pumpWidget(field(picks));
      await tester.enterText(find.byType(CortlandTextField), 'ap');
      await tester.pump();
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('Banana'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Apple')).dy,
        greaterThan(tester.getBottomLeft(find.byType(CortlandTextField)).dy),
      );
      await tester.tap(find.text('Apricot'));
      await tester.pump();
      expect(picks, ['Apricot']);
      expect(find.widgetWithText(CupertinoTextField, 'Apricot'), findsOneWidget);
    });

    testWidgets('picks with the arrow keys and Enter', (tester) async {
      final picks = <String>[];
      await tester.pumpWidget(field(picks));
      await tester.enterText(find.byType(CortlandTextField), 'a');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(picks, ['Apricot']);
    });
  });

  group('reorderable list', () {
    testWidgets('moves a row dragged by its handle', (tester) async {
      final rows = ['One', 'Two', 'Three'];
      await tester.pumpWidget(
        app(
          StatefulBuilder(
            builder: (context, setState) => CortlandReorderableList(
              onReorderItem: (from, to) => setState(() => rows.insert(to, rows.removeAt(from))),
              children: [
                for (final (index, row) in rows.indexed)
                  SizedBox(
                    key: ValueKey(row),
                    height: 40,
                    child: Row(
                      children: [
                        Expanded(child: Text(row)),
                        CortlandDragHandle(index: index, semanticLabel: 'Drag'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      final handle = find.descendant(of: find.byKey(const ValueKey('One')), matching: find.byType(CortlandDragHandle));
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await gesture.moveBy(const Offset(0, 22));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(rows, ['Two', 'Three', 'One']);
    });
  });

  group('labeled', () {
    testWidgets('draws its label like the text field does', (tester) async {
      await tester.pumpWidget(
        app(
          const Column(
            children: [
              CortlandLabeled(label: 'Account', child: SizedBox(height: 20)),
              CortlandTextField(label: 'Name'),
            ],
          ),
        ),
      );
      expect(tester.widget<Text>(find.text('Account')).style, tester.widget<Text>(find.text('Name')).style);
    });

    testWidgets('an error replaces the helper, in the danger color, and is announced', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const CortlandLabeled(
            label: 'Amount',
            helperText: 'In won',
            errorText: 'Enter an amount',
            child: SizedBox(height: 20),
          ),
        ),
      );
      final theme = CortlandTheme.of(tester.element(find.text('Amount')));
      expect(find.text('In won'), findsNothing);
      expect(tester.widget<Text>(find.text('Enter an amount')).style?.color, theme.danger);
      expect(tester.getSemantics(find.text('Enter an amount')), isSemantics(isLiveRegion: true));
      await tester.pumpWidget(
        app(const CortlandLabeled(label: 'Amount', helperText: 'In won', child: SizedBox(height: 20))),
      );
      expect(tester.widget<Text>(find.text('In won')).style?.color, isNot(theme.danger));
      handle.dispose();
    });
  });

  group('text form field', () {
    testWidgets('validates in a form, shows the message in red, and clears it once fixed', (tester) async {
      final form = GlobalKey<FormState>();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? changed;
      await tester.pumpWidget(
        app(
          Form(
            key: form,
            child: CortlandTextFormField(
              fieldKey: const Key('name'),
              controller: controller,
              label: 'Name',
              helperText: 'As on the card',
              validator: (text) => text.isEmpty ? 'Enter a name' : null,
              onChanged: (text) => changed = text,
            ),
          ),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      final theme = CortlandTheme.of(tester.element(find.text('Name')));
      expect(tester.widget<Text>(find.text('Enter a name')).style?.color, theme.danger);
      expect(find.text('As on the card'), findsNothing);
      await tester.enterText(find.byKey(const Key('name')), 'Wallet');
      expect(changed, 'Wallet');
      expect(form.currentState!.validate(), isTrue);
      await tester.pump();
      expect(find.text('Enter a name'), findsNothing);
      expect(find.text('As on the card'), findsOneWidget);
    });
  });

  group('checkbox tile', () {
    testWidgets('a tap anywhere on the row toggles it, and it is announced as checked', (tester) async {
      final handle = tester.ensureSemantics();
      final values = <bool>[];
      await tester.pumpWidget(
        app(
          CortlandCheckboxTile(
            checkboxKey: const Key('box'),
            value: true,
            onChanged: values.add,
            title: const Text('Groceries'),
            subtitle: const Text('Food'),
          ),
        ),
      );
      await tester.tap(find.text('Food'));
      await tester.tap(find.byKey(const Key('box')));
      expect(values, [false, false]);
      expect(
        tester.getSemantics(find.text('Groceries')),
        isSemantics(hasCheckedState: true, isChecked: true, hasEnabledState: true, isEnabled: true),
      );
      handle.dispose();
    });

    testWidgets('does nothing without a callback', (tester) async {
      await tester.pumpWidget(app(const CortlandCheckboxTile(value: false, onChanged: null, title: Text('Groceries'))));
      await tester.tap(find.text('Groceries'));
      expect(tester.takeException(), isNull);
      expect(tester.widget<CortlandCheckbox>(find.byType(CortlandCheckbox)).onChanged, isNull);
    });

    testWidgets('a mixed row becomes checked when tapped', (tester) async {
      bool? picked;
      await tester.pumpWidget(
        app(CortlandCheckboxTile(value: null, onChanged: (v) => picked = v, title: const Text('All'))),
      );
      await tester.tap(find.text('All'));
      expect(picked, isTrue);
    });

    testWidgets('is as tall as a switch row, at least 44 on touch in dark mode, and indents', (tester) async {
      await tester.pumpWidget(
        app(
          Column(
            children: [
              CortlandCheckboxTile(key: const Key('check'), value: false, onChanged: (_) {}, title: const Text('A')),
              CortlandSwitchTile(key: const Key('switch'), value: false, onChanged: (_) {}, title: const Text('B')),
              CortlandCheckboxTile(
                key: const Key('indented'),
                checkboxKey: const Key('inner'),
                value: false,
                onChanged: (_) {},
                indent: 24,
                title: const Text('C'),
                trailing: CortlandIconButton(
                  onPressed: () {},
                  tooltip: 'Open',
                  icon: const Icon(CupertinoIcons.chevron_down),
                ),
              ),
            ],
          ),
          dark: true,
          metrics: CortlandMetrics.touch,
        ),
      );
      final check = tester.getSize(find.byKey(const Key('check'))).height;
      expect(check, tester.getSize(find.byKey(const Key('switch'))).height);
      expect(check, greaterThanOrEqualTo(44));
      expect(
        tester.getRect(find.byKey(const Key('inner'))).left - tester.getRect(find.byKey(const Key('check'))).left,
        greaterThanOrEqualTo(24),
      );
      expect(find.byTooltip('Open'), findsOneWidget);
    });
  });

  group('color picker', () {
    const colors = [Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFF43A047)];

    testWidgets('a tapped swatch reports its index, and none reports null', (tester) async {
      int? picked = 99;
      await tester.pumpWidget(
        app(CortlandColorPicker(colors: colors, selected: 0, noneLabel: 'Auto', onChanged: (i) => picked = i)),
      );
      await tester.tap(find.byKey(const Key('color_2')));
      expect(picked, 2);
      await tester.tap(find.byKey(const Key('color_none')));
      expect(picked, isNull);
      expect(find.text('Auto'), findsOneWidget);
    });

    testWidgets('has no none swatch without its label, and a key prefix of its own', (tester) async {
      await tester.pumpWidget(
        app(CortlandColorPicker(colors: colors, selected: null, keyPrefix: 'cat_color', onChanged: (_) {})),
      );
      expect(find.byKey(const Key('cat_color_none')), findsNothing);
      expect(find.byKey(const Key('cat_color_1')), findsOneWidget);
    });

    testWidgets('the selected swatch says so to screen readers; a null onChanged disables it', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(CortlandColorPicker(colors: colors, selected: 1, noneLabel: 'Auto', onChanged: null)),
      );
      expect(
        tester.getSemantics(find.byKey(const Key('color_1'))),
        isSemantics(isButton: true, isSelected: true, hasSelectedState: true, hasEnabledState: true, isEnabled: false),
      );
      expect(
        tester.getSemantics(find.byKey(const Key('color_0'))),
        isSemantics(isButton: true, isSelected: false, hasSelectedState: true, hasEnabledState: true, isEnabled: false),
      );
      await tester.tap(find.byKey(const Key('color_0')), warnIfMissed: false);
      handle.dispose();
    });

    testWidgets('draws in dark mode with touch sizes', (tester) async {
      await tester.pumpWidget(
        app(
          CortlandColorPicker(colors: colors, selected: 0, noneLabel: 'Auto', onChanged: (_) {}),
          dark: true,
          metrics: CortlandMetrics.touch,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('confirm and text prompt', () {
    testWidgets('confirm gives true, cancel and Esc give false', (tester) async {
      final context = await host(tester);
      for (final how in ['ok', 'cancel', 'esc']) {
        bool? result;
        showCortlandConfirm(
          context: context,
          title: 'Delete the account?',
          message: 'Its transactions go too.',
          confirmLabel: 'Delete',
          cancelLabel: 'Cancel',
        ).then((v) => result = v);
        await tester.pumpAndSettle();
        expect(find.text('Its transactions go too.'), findsOneWidget);
        switch (how) {
          case 'ok':
            await tester.tap(find.byKey(const Key('confirm_ok')));
          case 'cancel':
            await tester.tap(find.text('Cancel'));
          default:
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        }
        await tester.pumpAndSettle();
        expect(result, how == 'ok', reason: how);
      }
    });

    testWidgets('a destructive confirm is in the danger color; an empty message shows no text', (tester) async {
      final context = await host(tester);
      showCortlandConfirm(
        context: context,
        title: 'Delete?',
        confirmLabel: 'Delete',
        cancelLabel: 'Cancel',
        destructive: true,
        confirmKey: const Key('confirm_delete'),
      );
      await tester.pumpAndSettle();
      final label = tester.element(
        find.descendant(of: find.byKey(const Key('confirm_delete')), matching: find.text('Delete')),
      );
      expect(DefaultTextStyle.of(label).style.color, CortlandTheme.of(label).danger);
      expect(
        find.descendant(of: find.byType(CortlandDialog), matching: find.byType(Text)),
        findsNWidgets(3),
        reason: 'title and two buttons only',
      );
    });

    testWidgets('the prompt returns the trimmed text; a failed check keeps it open; cancel gives null', (tester) async {
      final context = await host(tester);
      String? result = 'unset';
      showCortlandTextPrompt(
        context: context,
        title: 'New tag',
        label: 'Name',
        initial: 'Old',
        confirmLabel: 'Save',
        cancelLabel: 'Cancel',
        validator: (text) => text.trim().length < 2 ? 'Too short' : null,
      ).then((v) => result = v);
      await tester.pumpAndSettle();
      expect(find.text('Name'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('prompt_field')), 'x');
      await tester.tap(find.byKey(const Key('prompt_ok')));
      await tester.pumpAndSettle();
      expect(find.text('Too short'), findsOneWidget);
      expect(result, 'unset');
      await tester.enterText(find.byKey(const Key('prompt_field')), '  Travel ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(result, 'Travel');

      showCortlandTextPrompt(
        context: context,
        title: 'New tag',
        confirmLabel: 'Save',
        cancelLabel: 'Cancel',
      ).then((v) => result = v);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isNull);
    });
  });
}
