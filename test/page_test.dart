import 'package:cortland_ui/cortland_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, {bool open = false, VoidCallback? onClosed}) => tester.pumpWidget(
    CortlandTheme(
      data: CortlandThemeData.light(metrics: CortlandMetrics.touch),
      child: CupertinoApp(
        home: CortlandPage(
          topBar: const CortlandTopBar(title: Text('Items')),
          drawer: const Text('Folders'),
          drawerOpen: open,
          onDrawerClosed: onClosed,
          child: const Align(alignment: Alignment.bottomLeft, child: Text('Last')),
        ),
      ),
    ),
  );

  testWidgets('leaves room for the notch, the keyboard and the bar', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800)
      ..padding = const FakeViewPadding(top: 50, bottom: 30)
      ..viewPadding = const FakeViewPadding(top: 50, bottom: 30);
    addTearDown(tester.view.reset);
    await pump(tester);
    expect(tester.getRect(find.text('Items')).top, greaterThan(50));
    expect(tester.getRect(find.text('Last')).bottom, 770);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(tester.getRect(find.text('Last')).bottom, 500);
  });

  testWidgets('a tap on the status bar scrolls the list on the page to the top', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800)
      ..padding = const FakeViewPadding(top: 50)
      ..viewPadding = const FakeViewPadding(top: 50);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CortlandTheme(
        data: CortlandThemeData.light(metrics: CortlandMetrics.touch),
        child: CupertinoApp(
          home: CortlandPage(
            topBar: const CortlandTopBar(title: Text('Items')),
            child: ListView(children: [for (var i = 0; i < 100; i++) SizedBox(height: 40, child: Text('Row $i'))]),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Row 0'), findsNothing);
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.statusBar.name,
      SystemChannels.statusBar.codec.encodeMethodCall(const MethodCall('handleScrollToTop')),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('Row 0'), findsOneWidget);
  });

  testWidgets('the title is in the middle, and the actions are at the end', (tester) async {
    await tester.pumpWidget(
      CortlandTheme(
        data: CortlandThemeData.light(metrics: CortlandMetrics.touch),
        child: CupertinoApp(
          home: CortlandPage(
            topBar: CortlandTopBar(
              title: const Text('Items'),
              actions: [CortlandIconButton(icon: const Icon(CupertinoIcons.lock), tooltip: 'Lock', onPressed: () {})],
            ),
            child: const SizedBox(),
          ),
        ),
      ),
    );
    final page = tester.getRect(find.byType(CortlandPage));
    expect(tester.getCenter(find.text('Items')).dx, moreOrLessEquals(page.center.dx, epsilon: 1));
    expect(tester.getRect(find.byType(CortlandIconButton)).right, page.right - 8);
  });

  testWidgets('drawer opens, and closes by a tap beside it or a drag', (tester) async {
    var closed = 0;
    await pump(tester, onClosed: () => closed++);
    expect(find.text('Folders'), findsNothing);
    await pump(tester, open: true, onClosed: () => closed++);
    await tester.pumpAndSettle();
    expect(find.text('Folders'), findsOneWidget);
    await tester.tapAt(tester.getRect(find.byType(CortlandPage)).centerRight - const Offset(5, 0));
    expect(closed, 1);
    await tester.drag(find.text('Folders'), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(closed, 2);
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Folders'), findsNothing);
  });

  testWidgets('drawer opens by a swipe from the edge, and stays after a slip', (tester) async {
    final semantics = tester.ensureSemantics();
    var isOpen = false;
    await tester.pumpWidget(
      CortlandTheme(
        data: CortlandThemeData.light(metrics: CortlandMetrics.touch),
        child: CupertinoApp(
          home: StatefulBuilder(
            builder: (context, setState) => CortlandPage(
              drawer: const Text('Folders'),
              drawerOpen: isOpen,
              drawerCloseLabel: 'Close',
              onDrawerOpened: () => setState(() => isOpen = true),
              onDrawerClosed: () => setState(() => isOpen = false),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    await tester.dragFrom(const Offset(5, 300), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(isOpen, isTrue);
    await tester.dragFrom(const Offset(60, 300), const Offset(25, 0));
    await tester.pumpAndSettle();
    expect(isOpen, isTrue);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    tester.semantics.tap(find.semantics.byLabel('Close'));
    await tester.pumpAndSettle();
    expect(isOpen, isFalse);
    semantics.dispose();
  });

  group('top bar', () {
    Future<void> bar(WidgetTester tester, double width, Widget topBar) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 600);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        CortlandTheme(
          data: CortlandThemeData.light(metrics: CortlandMetrics.touch),
          child: CupertinoApp(
            home: CortlandSurface(
              child: Align(alignment: Alignment.topCenter, child: topBar),
            ),
          ),
        ),
      );
    }

    Widget icon(String tip) =>
        CortlandIconButton(icon: const Icon(CupertinoIcons.lock), tooltip: tip, onPressed: () {});

    testWidgets('keeps the title in the middle while there is room', (tester) async {
      await bar(
        tester,
        800,
        CortlandTopBar(leading: icon('Back'), title: const Text('Items'), actions: [icon('Lock')]),
      );
      expect(tester.getCenter(find.text('Items')).dx, moreOrLessEquals(400, epsilon: 1));
    });

    testWidgets('gives the buttons the room they need, and shortens a long title', (tester) async {
      await bar(
        tester,
        440,
        CortlandTopBar(
          title: const Text('Transaktion bearbeiten (Sammelbuchung)'),
          actions: [
            icon('Rule'),
            icon('Delete'),
            CortlandButton(onPressed: () {}, child: const Text('Speichern')),
            icon('Close'),
          ],
        ),
      );
      expect(tester.takeException(), isNull);
      for (final tip in ['Rule', 'Delete', 'Close']) {
        final rect = tester.getRect(find.byTooltip(tip));
        expect(rect.left >= 0 && rect.right <= 440, isTrue, reason: tip);
      }
      expect(find.text('Speichern').hitTestable(), findsOneWidget);
      final title = tester.renderObject<RenderParagraph>(find.text('Transaktion bearbeiten (Sammelbuchung)'));
      expect(title.didExceedMaxLines, isTrue);
      expect(
        tester.getRect(find.text('Transaktion bearbeiten (Sammelbuchung)')).right,
        lessThanOrEqualTo(tester.getRect(find.byTooltip('Rule')).left),
      );
    });

    testWidgets('shows a subtitle under the title and a row under both', (tester) async {
      await bar(
        tester,
        600,
        const CortlandTopBar(
          title: Text('Items'),
          subtitle: Text('3 items'),
          bottom: SizedBox(key: Key('b'), height: 20, width: 100),
        ),
      );
      expect(tester.getTopLeft(find.text('3 items')).dy, greaterThan(tester.getTopLeft(find.text('Items')).dy));
      final row = tester.getRect(find.byKey(const Key('b')));
      expect(row.top, greaterThanOrEqualTo(tester.getRect(find.text('3 items')).bottom));
      expect(row.bottom, lessThanOrEqualTo(tester.getRect(find.byType(CortlandDivider)).top));
    });

    testWidgets('keeps its height without a subtitle or bottom row', (tester) async {
      await bar(tester, 600, CortlandTopBar(title: const Text('Items'), actions: [icon('Lock')]));
      final theme = CortlandTheme.of(tester.element(find.text('Items')));
      expect(
        tester.getSize(find.byType(CortlandTopBar)).height,
        theme.metrics.controlHeight + 8 + tester.getSize(find.byType(CortlandDivider)).height,
      );
    });
  });
}
