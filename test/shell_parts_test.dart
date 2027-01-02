import 'dart:async';
import 'dart:math' as math;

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

    testWidgets('the badge label and icon stay readable on a light color', (tester) async {
      const light = Color(0xFFA9A9B0);
      await tester.pumpWidget(
        app(
          const Align(
            child: CortlandBadge(
              color: light,
              label: Row(mainAxisSize: MainAxisSize.min, children: [Icon(CupertinoIcons.check_mark), Text('Done')]),
            ),
          ),
        ),
      );
      final text = DefaultTextStyle.of(tester.element(find.text('Done'))).style.color!;
      final icon = IconTheme.of(tester.element(find.byType(Icon))).color!;
      expect(_contrast(text, light), greaterThanOrEqualTo(4.5));
      expect(_contrast(icon, light), greaterThanOrEqualTo(4.5));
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

    Widget hostApp(GlobalKey<NavigatorState> nav, Widget home, {bool dark = false}) => CortlandTheme(
      data: dark
          ? CortlandThemeData.dark(metrics: CortlandMetrics.touch)
          : CortlandThemeData.light(metrics: CortlandMetrics.touch),
      child: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844), padding: EdgeInsets.only(bottom: 34)),
        child: CupertinoApp(
          navigatorKey: nav,
          builder: (context, child) => CortlandToastHost(child: child!),
          home: CortlandSurface(child: home),
        ),
      ),
    );

    Rect toastRect(WidgetTester tester) =>
        tester.getRect(find.ancestor(of: find.text('Saved'), matching: find.byType(Container)).first);

    testWidgets('with a host, a toast sits above a tab bar', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        hostApp(
          nav,
          Column(
            children: [
              const Expanded(child: SizedBox.expand()),
              CortlandTabBar(key: const Key('tabs'), items: _tabs, selected: 0, onSelected: (_) {}),
            ],
          ),
        ),
      );
      showCortlandToast(nav.currentContext!, message: 'Saved');
      await tester.pump();
      expect(toastRect(tester).bottom, lessThanOrEqualTo(tester.getRect(find.byKey(const Key('tabs'))).top));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('with a host, a toast sits above an open bottom sheet', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(hostApp(nav, const SizedBox.expand()));
      unawaited(
        showCortlandBottomSheet<void>(
          context: nav.currentContext!,
          builder: (_) => const SizedBox(key: Key('sheet_body'), height: 200),
        ),
      );
      await tester.pumpAndSettle();
      showCortlandToast(nav.currentContext!, message: 'Saved');
      await tester.pump();
      final sheetTop = tester.getRect(find.byKey(const Key('sheet_body'))).top;
      expect(toastRect(tester).bottom, lessThanOrEqualTo(sheetTop));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the action is readable on the toast in both modes', (tester) async {
      for (final dark in [false, true]) {
        final nav = GlobalKey<NavigatorState>();
        await tester.pumpWidget(hostApp(nav, const SizedBox.expand(), dark: dark));
        showCortlandToast(nav.currentContext!, message: 'Saved', actionLabel: 'Edit', onAction: () {});
        await tester.pump();
        final box = tester.widget<Container>(
          find.ancestor(of: find.text('Saved'), matching: find.byType(Container)).first,
        );
        final background = (box.decoration! as BoxDecoration).color!;
        final label = tester.widget<Text>(find.text('Edit')).style!.color!;
        expect(_contrast(label, background), greaterThanOrEqualTo(4.5), reason: dark ? 'dark' : 'light');
        await tester.pumpWidget(const SizedBox());
      }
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

  group('messages', () {
    Widget messagesApp(GlobalKey<NavigatorState> nav, Widget home, {bool dark = false}) => CortlandTheme(
      data: dark
          ? CortlandThemeData.dark(metrics: CortlandMetrics.touch)
          : CortlandThemeData.light(metrics: CortlandMetrics.touch),
      child: MediaQuery(
        data: const MediaQueryData(size: Size(390, 844), padding: EdgeInsets.only(bottom: 34)),
        child: CupertinoApp(
          navigatorKey: nav,
          builder: (context, child) => CortlandMessages(child: child!),
          home: CortlandSurface(child: home),
        ),
      ),
    );

    Rect boxOf(WidgetTester tester, String text) =>
        tester.getRect(find.ancestor(of: find.text(text), matching: find.byType(Container)).first);

    testWidgets('maybeOf finds the host or gives null, and the text carries the given key', (tester) async {
      await tester.pumpWidget(app(const Text('Bare')));
      expect(CortlandMessages.maybeOf(tester.element(find.text('Bare'))), isNull);
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(messagesApp(nav, const SizedBox.expand()));
      final host = CortlandMessages.maybeOf(nav.currentContext!);
      expect(host, isNotNull);
      host!.show('Saved', messageKey: const Key('m'));
      await tester.pump();
      expect(tester.widget<Text>(find.byKey(const Key('m'))).data, 'Saved');
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('a message shown after its page closed stays above the next page', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(messagesApp(nav, const SizedBox.expand()));
      nav.currentState!.push(
        PageRouteBuilder<void>(pageBuilder: (_, _, _) => const CortlandSurface(child: Text('Editor'))),
      );
      await tester.pumpAndSettle();
      final host = CortlandMessages.maybeOf(tester.element(find.text('Editor')))!;
      nav.currentState!.pop();
      await tester.pumpAndSettle();
      host.show('Deleted');
      nav.currentState!.push(
        PageRouteBuilder<void>(pageBuilder: (_, _, _) => const CortlandSurface(child: Text('Next'))),
      );
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 1),
      );
      expect(find.text('Deleted'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('sit above a tab bar', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        messagesApp(
          nav,
          Column(
            children: [
              const Expanded(child: SizedBox.expand()),
              CortlandTabBar(key: const Key('tabs'), items: _tabs, selected: 0, onSelected: (_) {}),
            ],
          ),
        ),
      );
      await tester.pump();
      CortlandMessages.of(nav.currentContext!).show('Saved', actionLabel: 'Edit', onAction: () {});
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 1),
      );
      expect(boxOf(tester, 'Saved').bottom, lessThanOrEqualTo(tester.getRect(find.byKey(const Key('tabs'))).top));
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('a bar that goes away while a message is up gives its room back', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      Widget page({required bool bar}) => messagesApp(
        nav,
        Column(
          children: [
            const Expanded(child: SizedBox.expand()),
            if (bar) CortlandTabBar(items: _tabs, selected: 0, onSelected: (_) {}),
          ],
        ),
      );
      await tester.pumpWidget(page(bar: true));
      await tester.pump();
      CortlandMessages.of(nav.currentContext!).show('Saved');
      await tester.pump();
      final above = boxOf(tester, 'Saved').bottom;
      await tester.pumpWidget(page(bar: false));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(boxOf(tester, 'Saved').bottom, greaterThan(above));
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('sit above an open bottom sheet', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(messagesApp(nav, const SizedBox.expand()));
      unawaited(
        showCortlandBottomSheet<void>(
          context: nav.currentContext!,
          builder: (_) => const SizedBox(key: Key('sheet_body'), height: 200),
        ),
      );
      await tester.pumpAndSettle();
      CortlandMessages.of(nav.currentContext!).show('Saved');
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 1),
      );
      expect(boxOf(tester, 'Saved').bottom, lessThanOrEqualTo(tester.getRect(find.byKey(const Key('sheet_body'))).top));
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('the action is readable on the message in both modes', (tester) async {
      for (final dark in [false, true]) {
        final nav = GlobalKey<NavigatorState>();
        await tester.pumpWidget(messagesApp(nav, const SizedBox.expand(), dark: dark));
        CortlandMessages.of(nav.currentContext!).show('Saved', actionLabel: 'Edit', onAction: () {});
        await tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 1),
        );
        final theme = CortlandTheme.of(nav.currentContext!);
        final label = DefaultTextStyle.of(tester.element(find.text('Edit'))).style.color!;
        expect(_contrast(label, theme.menu), greaterThanOrEqualTo(4.5), reason: dark ? 'dark' : 'light');
        await tester.pump(const Duration(seconds: 4));
      }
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

double _luminance(Color c) {
  double channel(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final (x, y) = (_luminance(a), _luminance(b));
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}
