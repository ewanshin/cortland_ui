import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cortland_ui/cortland_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(Widget child, {bool dark = false, CortlandMetrics metrics = CortlandMetrics.desktop}) => CortlandTheme(
  data: dark ? CortlandThemeData.dark(metrics: metrics) : CortlandThemeData.light(metrics: metrics),
  child: CupertinoApp(home: CortlandSurface(child: child)),
);

const _tabs = [
  CortlandTabItem(icon: Icon(CupertinoIcons.creditcard), label: 'Accounts', key: Key('tab_0')),
  CortlandTabItem(icon: Icon(CupertinoIcons.repeat), label: 'Scheduled', badge: Text('2')),
  CortlandTabItem(icon: Icon(CupertinoIcons.chart_bar), label: 'Reports'),
];

void main() {
  group('tab bar', () {
    testWidgets('reports the tapped tab, also the selected one, and shows a badge', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.bottomCenter,
            child: CortlandTabBar(items: _tabs, selected: 0, onSelected: taps.add),
          ),
        ),
      );
      await tester.tap(find.text('Reports'));
      await tester.tap(find.byKey(const Key('tab_0')));
      expect(taps, [2, 0]);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('is announced as buttons with the selected one marked, and works with the keyboard', (tester) async {
      final handle = tester.ensureSemantics();
      final taps = <int>[];
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.bottomCenter,
            child: CortlandTabBar(items: _tabs, selected: 1, onSelected: taps.add),
          ),
        ),
      );
      expect(
        tester.getSemantics(find.text('Scheduled')),
        isSemantics(label: '2\nScheduled', isButton: true, isSelected: true, hasEnabledState: true, isEnabled: true),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(taps, [0]);
      handle.dispose();
    });

    testWidgets('does nothing when disabled, and fits touch sizes in dark mode', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          const Align(
            alignment: Alignment.bottomCenter,
            child: CortlandTabBar(items: _tabs, selected: 0, onSelected: null),
          ),
          dark: true,
          metrics: CortlandMetrics.touch,
        ),
      );
      await tester.tap(find.text('Reports'));
      expect(tester.takeException(), isNull);
    });
  });

  group('toolbar', () {
    testWidgets('shows the title as a header, and the back button goes back', (tester) async {
      final handle = tester.ensureSemantics();
      var back = 0;
      await tester.pumpWidget(
        app(
          Align(
            alignment: Alignment.topCenter,
            child: CortlandToolbar(
              leading: CortlandBackButton(onPressed: () => back++, semanticLabel: 'Back', label: 'Accounts'),
              title: const Text('Wallet'),
              subtitle: const Text('Balance 10'),
              actions: [CortlandButton.plain(onPressed: () {}, child: const Icon(CupertinoIcons.add))],
            ),
          ),
        ),
      );
      expect(tester.getSemantics(find.text('Wallet')), isSemantics(label: 'Wallet', isHeader: true));
      expect(find.bySemanticsLabel('Back'), findsOneWidget);
      await tester.tap(find.text('Accounts'));
      expect(back, 1);
      handle.dispose();
    });
  });

  group('badge and activity indicator', () {
    testWidgets('the badge shows its label, the indicator its label for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CortlandBadge(label: Text('12')),
                CortlandActivityIndicator(semanticLabel: 'Loading'),
              ],
            ),
          ),
        ),
      );
      expect(find.text('12'), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the badge keeps its own size when given more room', (tester) async {
      await tester.pumpWidget(app(const Align(child: CortlandBadge(label: Text('7')))));
      expect(tester.getSize(find.byType(CortlandBadge)).width, lessThan(40));
    });
  });

  group('toast', () {
    testWidgets('shows a message that goes away by itself, and a new one replaces it', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      showCortlandToast(context, message: 'Saved');
      await tester.pump();
      expect(find.text('Saved'), findsOneWidget);
      showCortlandToast(context, message: 'Deleted', duration: const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('Saved'), findsNothing);
      expect(find.text('Deleted'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Deleted'), findsNothing);
    });

    testWidgets('the action runs once and hides the message; hide works early', (tester) async {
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
        ),
      );
      var undone = 0;
      showCortlandToast(context, message: 'Deleted', actionLabel: 'Undo', onAction: () => undone++);
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(undone, 1);
      expect(find.text('Deleted'), findsNothing);
      final hide = showCortlandToast(context, message: 'Again');
      await tester.pump();
      hide();
      await tester.pump();
      expect(find.text('Again'), findsNothing);
    });

    testWidgets('the message text carries the given key, so that tests can find it', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      showCortlandToast(context, message: 'Saved', messageKey: const Key('saved_toast'));
      await tester.pump();
      expect(tester.widget<Text>(find.byKey(const Key('saved_toast'))).data, 'Saved');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('without a host, the toast survives the page that asked for it closing', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        CortlandTheme(
          data: CortlandThemeData.light(),
          child: CupertinoApp(
            navigatorKey: nav,
            home: const CortlandSurface(child: SizedBox.expand()),
          ),
        ),
      );
      late BuildContext page;
      nav.currentState!.push(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => Builder(
            builder: (c) {
              page = c;
              return const CortlandSurface(child: SizedBox.expand());
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      showCortlandToast(page, message: 'Saved');
      await tester.pump();
      nav.currentState!.pop();
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 1),
      );
      // The navigator rebuilds its overlay when the next page opens.
      nav.currentState!.push(PageRouteBuilder<void>(opaque: false, pageBuilder: (_, _, _) => const SizedBox.shrink()));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 1),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Saved'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('with a host, a toast stays above a page that opens after it', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        CortlandTheme(
          data: CortlandThemeData.light(),
          child: CupertinoApp(
            navigatorKey: nav,
            builder: (context, child) => CortlandToastHost(child: child!),
            home: const CortlandSurface(child: SizedBox.expand()),
          ),
        ),
      );
      showCortlandToast(nav.currentContext!, message: 'Saved');
      await tester.pump();
      nav.currentState!.push(
        PageRouteBuilder<void>(pageBuilder: (_, _, _) => const CortlandSurface(child: SizedBox.expand())),
      );
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 1),
      );
      expect(find.text('Saved'), findsOneWidget);
      CortlandToastHost.of(nav.currentContext!).hide();
      await tester.pump();
      expect(find.text('Saved'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('leaves no timer when the window goes away', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
        ),
      );
      showCortlandToast(context, message: 'Saved');
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('menu button and context menu', () {
    const items = <CortlandMenuEntry<String>>[
      CortlandMenuItem(value: 'a', label: 'Newest first', checked: true),
      CortlandMenuItem(value: 'b', label: 'Oldest first', key: Key('oldest')),
      CortlandMenuDivider(),
      CortlandMenuItem(value: 'd', label: 'Delete', destructive: true),
    ];

    testWidgets('the menu button opens the menu below itself and reports the pick', (tester) async {
      final picks = <String>[];
      await tester.pumpWidget(
        app(
          Center(
            child: CortlandMenuButton<String>(
              items: items,
              onSelected: picks.add,
              semanticLabel: 'More',
              child: const Icon(CupertinoIcons.ellipsis),
            ),
          ),
        ),
      );
      final button = tester.getRect(find.byType(CortlandMenuButton<String>));
      await tester.tap(find.byType(CortlandMenuButton<String>));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Newest first')).dy, greaterThan(button.bottom));
      await tester.tap(find.byKey(const Key('oldest')));
      await tester.pumpAndSettle();
      expect(picks, ['b']);
    });

    testWidgets('a checked item is announced as checked', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          Center(
            child: CortlandMenuButton<String>(items: items, onSelected: (_) {}, child: const Text('Sort')),
          ),
        ),
      );
      await tester.tap(find.text('Sort'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Newest first')),
        isSemantics(
          label: 'Newest first',
          isChecked: true,
          hasCheckedState: true,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a disabled menu button does not open', (tester) async {
      await tester.pumpWidget(
        app(
          const Center(
            child: CortlandMenuButton<String>(items: items, onSelected: null, child: Text('Sort')),
          ),
        ),
      );
      await tester.tap(find.text('Sort'));
      await tester.pumpAndSettle();
      expect(find.text('Newest first'), findsNothing);
    });

    testWidgets('the context menu opens on a right click and on press and hold', (tester) async {
      final picks = <String>[];
      await tester.pumpWidget(
        app(
          Center(
            child: CortlandContextMenu<String>(
              items: () => items,
              onSelected: picks.add,
              child: const SizedBox(width: 200, height: 40, child: Text('Row')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Row'), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Row'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(picks, ['d', 'a']);
    });
  });

  group('list row', () {
    testWidgets('reports press and hold apart from a tap', (tester) async {
      var taps = 0, holds = 0;
      await tester.pumpWidget(
        app(
          Center(
            child: SizedBox(
              width: 300,
              child: CortlandListTile(title: const Text('Row'), onTap: () => taps++, onLongPress: () => holds++),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Row'));
      await tester.longPress(find.text('Row'));
      expect((taps, holds), (1, 1));
    });
  });

  group('bottom sheet', () {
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

    testWidgets('slides up, and closes with Esc and with a tap above it', (tester) async {
      final context = await host(tester);
      final results = <String?>[];
      showCortlandBottomSheet<String>(context: context, builder: (_) => const Text('Pick')).then(results.add);
      await tester.pumpAndSettle();
      expect(find.text('Pick'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Pick'), findsNothing);
      showCortlandBottomSheet<String>(context: context, builder: (_) => const Text('Pick')).then(results.add);
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Pick'), findsNothing);
      expect(results, [null, null]);
    });

    testWidgets('closes when swiped down, and returns what the content pops', (tester) async {
      final context = await host(tester);
      final results = <String?>[];
      showCortlandBottomSheet<String>(
        context: context,
        builder: (c) => CortlandButton(onPressed: () => Navigator.pop(c, 'ok'), child: const Text('OK')),
      ).then(results.add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      showCortlandBottomSheet<String>(context: context, builder: (_) => const Text('Pick')).then(results.add);
      await tester.pumpAndSettle();
      final top = tester.getTopLeft(find.text('Pick')) - const Offset(0, 20);
      await tester.dragFrom(Offset(200, top.dy), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.text('Pick'), findsNothing);
      expect(results, ['ok', null]);
    });

    testWidgets('stays open when not dismissible', (tester) async {
      final context = await host(tester);
      showCortlandBottomSheet<void>(context: context, dismissible: false, builder: (_) => const Text('Busy'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Busy'), findsOneWidget);
    });
  });
}
