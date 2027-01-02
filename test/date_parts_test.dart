import 'package:cortland_ui/cortland_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

Widget app(Widget child, {bool dark = false}) => CortlandTheme(
  data: dark ? CortlandThemeData.dark() : CortlandThemeData.light(),
  child: CupertinoApp(home: CortlandSurface(child: child)),
);

Future<void> size(WidgetTester t, double w, double h) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Widget popover({required VoidCallback onClose, double height = 100, Object? groupId}) => CortlandPopover(
  open: true,
  onClose: onClose,
  groupId: groupId,
  popover: SizedBox(key: const Key('pop'), height: height),
  child: const ColoredBox(key: Key('anchor'), color: Color(0xFF2060C0), child: SizedBox(width: 80, height: 40)),
);

Widget at(double top, double left, Widget child) => Align(
  alignment: Alignment.topLeft,
  child: Padding(
    padding: EdgeInsets.only(top: top, left: left),
    child: child,
  ),
);

void main() {
  setUpAll(() => initializeDateFormatting());

  group('popover', () {
    testWidgets('opens below its child and reports a tap outside, not one on the child', (t) async {
      await size(t, 400, 800);
      var closed = 0;
      await t.pumpWidget(app(at(100, 20, popover(onClose: () => closed++))));
      await t.pump();
      expect(
        t.getRect(find.byKey(const Key('pop'))).top,
        greaterThanOrEqualTo(t.getRect(find.byKey(const Key('anchor'))).bottom),
      );
      await t.tapAt(const Offset(300, 600));
      await t.pump();
      expect(closed, 1);
      await t.tap(find.byKey(const Key('anchor')));
      await t.pump();
      expect(closed, 1);
    });

    testWidgets('a tap on another widget of the same group is not outside', (t) async {
      await size(t, 400, 800);
      var closed = 0;
      const group = 'dates';
      await t.pumpWidget(
        app(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 100),
              popover(onClose: () => closed++, groupId: group),
              const SizedBox(height: 300),
              const TapRegion(
                groupId: group,
                child: ColoredBox(
                  color: Color(0xFF808080),
                  child: SizedBox(key: Key('other'), width: 80, height: 40),
                ),
              ),
            ],
          ),
        ),
      );
      await t.pump();
      await t.tap(find.byKey(const Key('other')));
      await t.pump();
      expect(closed, 0);
      await t.tapAt(const Offset(350, 780));
      expect(closed, 1);
    });

    testWidgets('Esc inside it reports a close', (t) async {
      await size(t, 400, 800);
      var closed = 0;
      await t.pumpWidget(
        app(
          at(
            100,
            20,
            CortlandPopover(
              open: true,
              onClose: () => closed++,
              popover: const Focus(autofocus: true, child: SizedBox(key: Key('pop'), height: 100)),
              child: const SizedBox(width: 80, height: 40),
            ),
          ),
        ),
      );
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      expect(closed, 1);
    });

    testWidgets('goes above when there is no room below', (t) async {
      await size(t, 400, 800);
      await t.pumpWidget(app(at(700, 20, popover(onClose: () {}, height: 300))));
      await t.pump();
      expect(
        t.getRect(find.byKey(const Key('pop'))).bottom,
        lessThanOrEqualTo(t.getRect(find.byKey(const Key('anchor'))).top),
      );
    });

    testWidgets('narrows to a narrow window and stays in it', (t) async {
      await size(t, 320, 800);
      await t.pumpWidget(app(at(100, 250, popover(onClose: () {}))));
      await t.pump();
      final pop = t.getRect(find.byKey(const Key('pop')));
      expect(pop.left, greaterThanOrEqualTo(16));
      expect(pop.right, lessThanOrEqualTo(304));
      expect(pop.width, lessThanOrEqualTo(288));
    });

    testWidgets('reports a close when the list around it scrolls', (t) async {
      await size(t, 400, 800);
      var closed = 0;
      await t.pumpWidget(
        app(
          ListView(
            children: [
              const SizedBox(height: 100),
              popover(onClose: () => closed++),
              const SizedBox(height: 1500),
            ],
          ),
        ),
      );
      await t.pump();
      await t.drag(find.byType(ListView), const Offset(0, -100));
      await t.pump();
      expect(closed, greaterThan(0));
    });

    testWidgets('follows its child when the layout above it changes without a rebuild', (t) async {
      await size(t, 400, 800);
      final height = ValueNotifier<double>(100);
      addTearDown(height.dispose);
      await t.pumpWidget(
        app(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder<double>(
                valueListenable: height,
                builder: (_, v, _) => SizedBox(height: v),
              ),
              popover(onClose: () {}),
            ],
          ),
        ),
      );
      await t.pump();
      expect(t.getRect(find.byKey(const Key('pop'))).top, t.getRect(find.byKey(const Key('anchor'))).bottom + 6);
      height.value = 250;
      await t.pump();
      expect(t.getRect(find.byKey(const Key('anchor'))).top, 250);
      expect(t.getRect(find.byKey(const Key('pop'))).top, t.getRect(find.byKey(const Key('anchor'))).bottom + 6);
    });

    testWidgets('stays in the window when there is room neither above nor below', (t) async {
      await size(t, 400, 400);
      await t.pumpWidget(app(at(180, 20, popover(onClose: () {}, height: 300))));
      await t.pump();
      final pop = t.getRect(find.byKey(const Key('pop')));
      expect(pop.top, greaterThanOrEqualTo(16));
      expect(pop.bottom, lessThanOrEqualTo(384));
    });

    testWidgets('open can change during the parent build; closed, it ignores taps outside', (t) async {
      await size(t, 400, 800);
      final open = ValueNotifier(false);
      addTearDown(open.dispose);
      var closed = 0;
      await t.pumpWidget(
        app(
          Align(
            alignment: Alignment.topLeft,
            child: ValueListenableBuilder<bool>(
              valueListenable: open,
              builder: (context, v, _) => CortlandPopover(
                open: v,
                onClose: () => closed++,
                popover: const SizedBox(key: Key('pop'), height: 100),
                child: const SizedBox(key: Key('anchor'), width: 80, height: 40),
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('pop')), findsNothing);
      await t.tapAt(const Offset(300, 600));
      expect(closed, 0);
      open.value = true;
      await t.pump();
      expect(find.byKey(const Key('pop')), findsOneWidget);
      open.value = false;
      await t.pump();
      expect(find.byKey(const Key('pop')), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('keeps above the keyboard, shrinking if it must', (t) async {
      await size(t, 400, 800);
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpWidget(app(at(400, 20, popover(onClose: () {}, height: 300))));
      await t.pump();
      var pop = t.getRect(find.byKey(const Key('pop')));
      expect(pop.bottom, lessThanOrEqualTo(800 - 300 - 16));
      expect(pop.top, greaterThanOrEqualTo(16));
      await t.pumpWidget(app(at(200, 20, popover(onClose: () {}, height: 600))));
      await t.pump();
      pop = t.getRect(find.byKey(const Key('pop')));
      expect(pop.bottom, lessThanOrEqualTo(800 - 300 - 16));
      expect(pop.top, greaterThanOrEqualTo(16));
    });

    testWidgets('keeps clear of the notch at the top', (t) async {
      await size(t, 400, 800);
      t.view.viewPadding = const FakeViewPadding(top: 60);
      await t.pumpWidget(app(at(300, 20, popover(onClose: () {}, height: 750))));
      await t.pump();
      final pop = t.getRect(find.byKey(const Key('pop')));
      expect(pop.top, greaterThanOrEqualTo(60 + 16));
      expect(pop.bottom, lessThanOrEqualTo(800 - 16));
    });
  });

  group('calendar', () {
    Widget calendar({
      DateTime? selected,
      DateTime? rangeTo,
      ValueChanged<DateTime>? onPick,
      int firstDayOfWeek = DateTime.monday,
      Locale locale = const Locale('en'),
      bool dark = false,
    }) => app(
      SizedBox(
        width: 300,
        child: CortlandCalendar(
          selected: selected ?? DateTime(2026, 10, 13),
          rangeTo: rangeTo,
          today: DateTime(2026, 10, 13),
          onPick: onPick ?? (_) {},
          locale: locale,
          firstDayOfWeek: firstDayOfWeek,
          previousMonthLabel: 'Previous month',
          nextMonthLabel: 'Next month',
        ),
      ),
      dark: dark,
    );

    BoxDecoration dayCircle(WidgetTester t, String iso) =>
        t
                .widget<Container>(
                  find.descendant(of: find.byKey(Key('dtc_day_$iso')), matching: find.byType(Container)),
                )
                .decoration!
            as BoxDecoration;

    testWidgets('fills the picked day, rings today, and reports a tapped day without its time', (t) async {
      DateTime? picked;
      await t.pumpWidget(calendar(selected: DateTime(2026, 10, 20, 15, 30), onPick: (d) => picked = d));
      final theme = CortlandTheme.of(t.element(find.byType(CortlandCalendar)));
      expect(dayCircle(t, '2026-10-20').color, theme.accent);
      expect(dayCircle(t, '2026-10-13').border, isNotNull);
      expect(dayCircle(t, '2026-10-14').color, isNull);
      await t.tap(find.byKey(const Key('dtc_day_2026-10-22')));
      expect(picked, DateTime(2026, 10, 22));
    });

    testWidgets('paints the days of a range between its two ends', (t) async {
      await t.pumpWidget(calendar(selected: DateTime(2026, 10, 20), rangeTo: DateTime(2026, 10, 5)));
      final theme = CortlandTheme.of(t.element(find.byType(CortlandCalendar)));
      final band = theme.accent.withValues(alpha: 0.22);
      bool banded(String iso) => t
          .widgetList<ColoredBox>(
            find.descendant(of: find.byKey(Key('dtc_day_$iso')), matching: find.byType(ColoredBox)),
          )
          .any((b) => b.color == band);
      expect(dayCircle(t, '2026-10-05').color, theme.accent);
      expect(dayCircle(t, '2026-10-20').color, theme.accent);
      expect(banded('2026-10-12'), isTrue);
      expect(banded('2026-10-21'), isFalse);
      expect(banded('2026-10-04'), isFalse);
    });

    testWidgets('moves between months and back to the picked one', (t) async {
      await t.pumpWidget(calendar());
      expect(find.text('October 2026'), findsOneWidget);
      await t.tap(find.byKey(const Key('dtc_cal_next')));
      await t.pump();
      expect(find.text('November 2026'), findsOneWidget);
      await t.tap(find.byKey(const Key('dtc_cal_prev')));
      await t.tap(find.byKey(const Key('dtc_cal_prev')));
      await t.pump();
      expect(find.text('September 2026'), findsOneWidget);
      await t.tap(find.byKey(const Key('dtc_cal_this')));
      await t.pump();
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.byTooltip('Next month'), findsOneWidget);
      expect(find.byTooltip('Previous month'), findsOneWidget);
    });

    testWidgets('starts weeks on the given day; the first row holds the 1st', (t) async {
      await t.pumpWidget(calendar());
      // 1 October 2026 is a Thursday: from Monday, the row starts on 28 September.
      expect(find.byKey(const Key('dtc_day_2026-09-28')), findsOneWidget);
      expect(find.byKey(const Key('dtc_day_2026-09-27')), findsNothing);
      await t.pumpWidget(calendar(selected: DateTime(2026, 11, 1), firstDayOfWeek: DateTime.sunday));
      // 1 November 2026 is a Sunday: no days of October before it.
      expect(find.byKey(const Key('dtc_day_2026-11-01')), findsOneWidget);
      expect(find.byKey(const Key('dtc_day_2026-10-31')), findsNothing);
      expect(find.byKey(const Key('dtc_day_2026-12-12')), findsOneWidget);
      expect(find.text(DateFormat.E('en').format(DateTime(2026, 11, 1))), findsOneWidget);
    });

    testWidgets('names the month and days in the given language', (t) async {
      await t.pumpWidget(calendar(locale: const Locale('ko')));
      expect(find.text(DateFormat.yMMMM('ko').format(DateTime(2026, 10))), findsOneWidget);
      expect(find.text(DateFormat.E('ko').format(DateTime(2026, 10, 12))), findsOneWidget);
    });

    testWidgets('shows the month of a new picked day', (t) async {
      await t.pumpWidget(calendar());
      await t.pumpWidget(calendar(selected: DateTime(2027, 2, 1)));
      expect(find.text('February 2027'), findsOneWidget);
    });

    testWidgets('draws in dark mode', (t) async {
      await t.pumpWidget(calendar(dark: true));
      expect(t.takeException(), isNull);
    });
  });
}
