import 'dart:ui';

import 'package:cortland_ui/cortland_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(Widget child, {CortlandThemeData? theme, double textScale = 1}) => CortlandTheme(
  data: theme ?? CortlandThemeData.light(metrics: CortlandMetrics.desktop),
  child: CupertinoApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: CortlandMessages(child: child!),
    ),
    home: CortlandSurface(child: Center(child: child)),
  ),
);

EditableText editable(WidgetTester tester) => tester.widget(find.byType(EditableText));

void main() {
  group('text field', () {
    testWidgets('shows a label, and help or an error below', (tester) async {
      final semantics = tester.ensureSemantics();
      Widget field({String? error}) => app(
        SizedBox(
          width: 200,
          child: CortlandTextField(label: 'Name', helperText: 'As on the card', errorText: error),
        ),
      );
      await tester.pumpWidget(field());
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('As on the card'), findsOneWidget);
      expect(tester.getSemantics(find.byType(EditableText)), isSemantics(label: 'Name', isTextField: true));
      await tester.pumpWidget(field(error: 'Missing'));
      expect(find.text('As on the card'), findsNothing);
      expect(tester.getSemantics(find.text('Missing')), isSemantics(label: 'Missing', isLiveRegion: true));
      semantics.dispose();
    });

    testWidgets('a button inside stays a button of its own', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 200,
            child: CortlandTextField(
              label: 'Password',
              suffix: CortlandIconButton(
                small: true,
                icon: const Icon(CupertinoIcons.eye),
                tooltip: 'Show',
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      expect(tester.getSemantics(find.byType(EditableText)), isSemantics(label: 'Password', isTextField: true));
      expect(tester.getSemantics(find.byType(CortlandButton)), isSemantics(label: '', tooltip: 'Show', isButton: true));
      semantics.dispose();
    });

    testWidgets('a check box with a text starts where its column does', (tester) async {
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 300,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [CortlandCheckbox(value: true, onChanged: (_) {}, child: const Text('Digits'))],
            ),
          ),
        ),
      );
      expect(
        tester.getRect(find.text('Digits')).left - tester.getRect(find.byType(CortlandCheckbox)).left,
        lessThan(40),
      );
    });

    testWidgets('a click on a button inside keeps the focus on a computer', (tester) async {
      var clicks = 0;
      await tester.pumpWidget(
        app(
          SizedBox(
            width: 200,
            child: CortlandTextField(
              autofocus: true,
              suffix: CortlandIconButton(
                small: true,
                icon: const Icon(CupertinoIcons.eye),
                tooltip: 'Show',
                onPressed: () => clicks++,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byType(CortlandIconButton), kind: PointerDeviceKind.mouse);
      await tester.pump();
      expect(clicks, 1);
      expect(editable(tester).focusNode.hasFocus, isTrue);
    }, variant: const TargetPlatformVariant({TargetPlatform.windows, TargetPlatform.macOS}));

    testWidgets('a tap on the label starts editing', (tester) async {
      await tester.pumpWidget(app(const SizedBox(width: 200, child: CortlandTextField(label: 'Name'))));
      await tester.tap(find.text('Name'));
      await tester.pump();
      expect(editable(tester).focusNode.hasFocus, isTrue);
    });

    testWidgets('corrects text unless it is hidden or told not to', (tester) async {
      await tester.pumpWidget(app(const CortlandTextField()));
      expect((editable(tester).autocorrect, editable(tester).enableSuggestions), (true, true));
      await tester.pumpWidget(app(const CortlandTextField(obscureText: true)));
      expect((editable(tester).autocorrect, editable(tester).enableSuggestions), (false, false));
      await tester.pumpWidget(app(const CortlandTextField(autocorrect: false)));
      expect((editable(tester).autocorrect, editable(tester).enableSuggestions), (false, false));
    });

    testWidgets('grows with its lines', (tester) async {
      await tester.pumpWidget(app(const SizedBox(width: 200, child: CortlandTextField(maxLines: null))));
      final low = tester.getSize(find.byType(CortlandTextField)).height;
      await tester.enterText(find.byType(CortlandTextField), 'a\nb\nc');
      await tester.pump();
      expect(tester.getSize(find.byType(CortlandTextField)).height, greaterThan(low + 20));
    });
  });

  testWidgets('icon button has a name and a tooltip', (tester) async {
    final semantics = tester.ensureSemantics();
    var count = 0;
    await tester.pumpWidget(
      app(CortlandIconButton(icon: const Icon(CupertinoIcons.add), tooltip: 'Add', onPressed: () => count++)),
    );
    expect(tester.getSemantics(find.byType(CortlandButton)), isSemantics(label: '', tooltip: 'Add', isButton: true));
    await tester.tap(find.byTooltip('Add'));
    expect(count, 1);
    semantics.dispose();
  });

  testWidgets('button with an icon wraps a long text', (tester) async {
    await tester.pumpWidget(
      app(
        SizedBox(
          width: 140,
          child: CortlandButton(
            icon: const Icon(CupertinoIcons.add),
            onPressed: () {},
            child: const Text('A long text in here'),
          ),
        ),
      ),
    );
    expect(find.byIcon(CupertinoIcons.add), findsOneWidget);
    expect(tester.getSize(find.byType(CortlandButton)).height, greaterThan(30));
    expect(tester.takeException(), isNull);
  });

  group('slider', () {
    late double value;
    Widget slider({bool enabled = true}) => app(
      StatefulBuilder(
        builder: (context, setState) => SizedBox(
          width: 220,
          child: CortlandSlider(
            value: value,
            min: 8,
            max: 64,
            divisions: 56,
            semanticLabel: 'Length',
            onChanged: enabled ? (v) => setState(() => value = v) : null,
          ),
        ),
      ),
    );

    testWidgets('moves by click, drag and keys in steps', (tester) async {
      value = 20;
      await tester.pumpWidget(slider());
      final box = tester.getRect(find.byType(CortlandSlider));
      await tester.tapAt(box.centerRight - const Offset(1, 0));
      await tester.pump();
      expect(value, 64);
      await tester.dragFrom(box.centerRight - const Offset(4, 0), const Offset(-400, 0));
      await tester.pump();
      expect(value, 8);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(value, 9);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(value, 8);
    });

    testWidgets('can be changed by a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      value = 20;
      await tester.pumpWidget(slider());
      final node = tester.getSemantics(find.byType(CortlandSlider));
      expect(node, isSemantics(label: 'Length', value: '20', isSlider: true, hasIncreaseAction: true));
      tester.binding.performSemanticsAction(
        SemanticsActionEvent(type: SemanticsAction.increase, nodeId: node.id, viewId: tester.view.viewId),
      );
      await tester.pump();
      expect(value, 21);
      semantics.dispose();
    });

    testWidgets('does nothing when disabled', (tester) async {
      value = 20;
      await tester.pumpWidget(slider(enabled: false));
      await tester.tapAt(tester.getRect(find.byType(CortlandSlider)).centerRight - const Offset(1, 0));
      expect(value, 20);
    });
  });

  testWidgets('menu button runs the picked item', (tester) async {
    var picked = '';
    await tester.pumpWidget(
      app(
        CortlandMenuButton<String>(
          tooltip: 'More',
          icon: const Icon(CupertinoIcons.ellipsis),
          items: const [
            CortlandMenuItem(value: 'r', label: 'Rename'),
            CortlandMenuItem(value: 'd', label: 'Delete', destructive: true),
          ],
          onSelected: (value) => picked = value,
        ),
      ),
    );
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    final button = tester.getRect(find.byType(CortlandMenuButton<String>));
    expect(tester.getRect(find.text('Rename')).top, greaterThan(button.bottom - 1));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(picked, 'd');
    expect(find.text('Rename'), findsNothing);
  });

  testWidgets('expander shows its content when asked', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(const CortlandExpander(title: Text('Details'), child: Text('Inside'))));
    expect(find.text('Inside'), findsNothing);
    expect(tester.getSemantics(find.text('Details')), isSemantics(hasExpandedState: true, isExpanded: false));
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('Inside'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('switch tile toggles anywhere on the row', (tester) async {
    final semantics = tester.ensureSemantics();
    var on = false;
    await tester.pumpWidget(
      app(CortlandSwitchTile(title: const Text('Sync'), value: on, onChanged: (value) => on = value)),
    );
    expect(tester.getSemantics(find.text('Sync')), isSemantics(label: 'Sync', isToggled: false, hasToggledState: true));
    await tester.tap(find.text('Sync'));
    expect(on, isTrue);
    semantics.dispose();
  });

  testWidgets('progress ring says how much is left', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(const CortlandProgressRing(value: 0.5, semanticLabel: 'Time')));
    expect(tester.getSemantics(find.byType(CortlandProgressRing)), isSemantics(label: 'Time', value: '50%'));
    semantics.dispose();
  });

  testWidgets('a dialog tells its name, and its content stays visible with little room', (tester) async {
    final semantics = tester.ensureSemantics();
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 568)
      ..viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(const Text('Page'), textScale: 3));
    showCortlandSheet<void>(
      context: tester.element(find.text('Page')),
      builder: (context) => CortlandSheet(
        title: const Text('New'),
        actions: [
          CortlandButton(onPressed: () {}, child: const Text('Start another way')),
          CortlandButton.primary(onPressed: () {}, child: const Text('Create')),
        ],
        child: const CortlandTextField(label: 'Password'),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSemantics(find.text('New')), isSemantics(label: 'New', namesRoute: true, isHeader: true));
    await tester.ensureVisible(find.byType(EditableText));
    await tester.pumpAndSettle();
    expect(find.byType(EditableText).hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Create').hitTestable(), findsOneWidget);
    semantics.dispose();
  });

  group('messages', () {
    testWidgets('go away, and a new one replaces the last', (tester) async {
      await tester.pumpWidget(app(const Text('Page')));
      final messages = CortlandMessages.of(tester.element(find.text('Page')));
      messages.show('One');
      await tester.pump(const Duration(seconds: 1));
      messages.show('Two', duration: const Duration(seconds: 3));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('One'), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Two'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Two'), findsNothing);
    });

    testWidgets('do not get in the way of what is below', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        app(
          SizedBox.expand(
            child: CortlandButton(onPressed: () => taps++, child: const Text('Page')),
          ),
        ),
      );
      CortlandMessages.of(tester.element(find.text('Page'))).show('Saved');
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 1),
      );
      await tester.tapAt(tester.getCenter(find.text('Saved')));
      expect(taps, 1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('fit a narrow window with large text', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(const Text('Page'), textScale: 3));
      CortlandMessages.of(tester.element(find.text('Page')))
          .show('Moved to the recycle bin', actionLabel: 'Undo that now', onAction: () {});
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.text('Moved to the recycle bin')).width, greaterThan(150));
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('can wait for the one before', (tester) async {
      await tester.pumpWidget(app(const Text('Page')));
      CortlandMessages.of(tester.element(find.text('Page')))
        ..show('One', duration: const Duration(seconds: 2))
        ..show('Two', waits: true);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect((find.text('One').evaluate().length, find.text('Two').evaluate().length), (1, 0));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 500));
      expect((find.text('One').evaluate().length, find.text('Two').evaluate().length), (0, 1));
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('can offer an action, over a dialog too', (tester) async {
      var undone = 0;
      await tester.pumpWidget(app(const Text('Page')));
      final context = tester.element(find.text('Page'));
      showCortlandDialog<void>(
        context: context,
        builder: (_) => const CortlandDialog(title: Text('Question'), actions: []),
      );
      await tester.pumpAndSettle();
      CortlandMessages.of(context).show('Deleted', actionLabel: 'Undo', onAction: () => undone++);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Deleted'), findsNothing);
      expect(find.text('Question'), findsOneWidget);
    });

    testWidgets('are read aloud', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app(const Text('Page')));
      CortlandMessages.of(tester.element(find.text('Page'))).show('Copied');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.getSemantics(find.text('Copied')), isSemantics(label: 'Copied', isLiveRegion: true));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      semantics.dispose();
    });
  });

  testWidgets('Esc does not close a dialog whose content says no', (tester) async {
    var busy = true;
    await tester.pumpWidget(app(const Text('Page')));
    showCortlandDialog<void>(
      context: tester.element(find.text('Page')),
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => PopScope(
          canPop: !busy,
          child: CortlandDialog(
            title: const Text('Working'),
            width: 500,
            actions: [CortlandButton(onPressed: () => setState(() => busy = false), child: const Text('Finish'))],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Working'), findsOneWidget);
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Working'), findsNothing);
  });
}
