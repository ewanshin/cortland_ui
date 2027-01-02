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
  fieldTests();
  rangeTests();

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

// ---------------------------------------------------------------------------
// Date and time field
// ---------------------------------------------------------------------------

class FieldHost extends StatefulWidget {
  const FieldHost({
    super.key,
    required this.date,
    required this.time,
    this.style = CortlandDateTimeStyle.desktop,
    this.showTime = true,
    this.showCalendar = true,
    this.inlineCalendar = false,
    this.use24Hour = false,
    this.inList = false,
    this.dateEditable = true,
    this.locale = const Locale('ko'),
  });

  final DateTime? date;
  final CortlandTime? time;
  final CortlandDateTimeStyle style;
  final bool showTime;
  final bool showCalendar;
  final bool inlineCalendar;
  final bool use24Hour;
  final bool inList;
  final bool dateEditable;
  final Locale locale;

  @override
  State<FieldHost> createState() => FieldHostState();
}

class FieldHostState extends State<FieldHost> {
  late DateTime? date = widget.date;
  late CortlandTime? time = widget.time;
  final dates = <DateTime>[];
  final times = <CortlandTime>[];
  final next = TextEditingController();

  @override
  void dispose() {
    next.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = CortlandDateTimeField(
      date: date,
      time: time,
      style: widget.style,
      locale: widget.locale,
      use24Hour: widget.use24Hour,
      amKeys: const {'a', 'ㅁ'},
      pmKeys: const {'p', 'ㅔ'},
      showTime: widget.showTime,
      showCalendar: widget.showCalendar,
      inlineCalendar: widget.inlineCalendar,
      dateKey: const Key('tx_date'),
      timeKey: const Key('tx_time'),
      todayLabel: 'Today',
      yesterdayLabel: 'Yesterday',
      nowLabel: 'Now',
      onDate: widget.dateEditable
          ? (v) => setState(() {
              dates.add(v);
              date = v;
            })
          : null,
      onTime: (v) => setState(() {
        times.add(v);
        time = v;
      }),
    );
    return widget.inList
        ? ListView(
            children: [
              for (var i = 0; i < 3; i++) const SizedBox(height: 120),
              Align(alignment: Alignment.centerLeft, child: field),
              for (var i = 0; i < 10; i++) const SizedBox(height: 120),
            ],
          )
        : Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                field,
                CortlandTextField(key: const Key('next'), controller: next),
              ],
            ),
          );
  }
}

Future<FieldHostState> pumpField(
  WidgetTester t, {
  DateTime? date,
  bool noDate = false,
  CortlandTime? time = const CortlandTime(1, 15),
  CortlandDateTimeStyle style = CortlandDateTimeStyle.desktop,
  bool showTime = true,
  bool showCalendar = true,
  bool inlineCalendar = false,
  bool use24Hour = false,
  bool inList = false,
  bool dateEditable = true,
  Locale locale = const Locale('ko'),
}) async {
  await size(t, 800, 900);
  await t.pumpWidget(
    app(
      FieldHost(
        date: noDate ? null : date ?? DateTime(2026, 11, 13),
        time: time,
        style: style,
        showTime: showTime,
        showCalendar: showCalendar,
        inlineCalendar: inlineCalendar,
        use24Hour: use24Hour,
        inList: inList,
        dateEditable: dateEditable,
        locale: locale,
      ),
    ),
  );
  await t.pump();
  return t.state<FieldHostState>(find.byType(FieldHost));
}

Future<void> press(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await t.pump();
}

Future<void> type(WidgetTester t, String chars) async {
  for (final c in chars.split('')) {
    final key = switch (c) {
      'a' => LogicalKeyboardKey.keyA,
      'p' => LogicalKeyboardKey.keyP,
      'ㅔ' => LogicalKeyboardKey.keyP,
      _ => LogicalKeyboardKey(LogicalKeyboardKey.digit0.keyId + int.parse(c)),
    };
    await t.sendKeyEvent(key, character: c);
    await t.pump();
  }
}

Future<void> tapSegment(WidgetTester t, String name) async {
  await t.tap(find.byKey(Key('dtc_seg_$name')));
  await t.pump();
}

final calendarPopover = find.byKey(const Key('dtc_calendar'));

DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

void fieldTests() {
  testWidgets('the month arrows and the stepper draw without an icon font', (t) async {
    await pumpField(t);
    await tapSegment(t, 'day');
    expect(find.byKey(const Key('dtc_calendar')), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  group('date and time field, desktop', () {
    testWidgets('a tapped part is selected; up adds a day', (t) async {
      final host = await pumpField(t);
      await tapSegment(t, 'day');
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.dates, [DateTime(2026, 11, 14)]);
      expect(host.times, isEmpty);
    });

    testWidgets('up and down run round each part without carrying', (t) async {
      final host = await pumpField(t, time: const CortlandTime(12, 59));
      await tapSegment(t, 'minute');
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.times.last, const CortlandTime(12, 0));
      await tapSegment(t, 'hour');
      await press(t, LogicalKeyboardKey.arrowUp);
      // 12 PM → 1 PM, then back round to 12 PM; the half of the day stays.
      expect(host.times.last, const CortlandTime(13, 0));
      await press(t, LogicalKeyboardKey.arrowDown);
      await press(t, LogicalKeyboardKey.arrowDown);
      expect(host.times.last, const CortlandTime(23, 0));
      await tapSegment(t, 'ampm');
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.times.last, const CortlandTime(11, 0));
    });

    testWidgets('with a 24-hour clock there is no AM/PM part and hours run 0 to 23', (t) async {
      final host = await pumpField(t, use24Hour: true, time: const CortlandTime(23, 15));
      expect(find.byKey(const Key('dtc_seg_ampm')), findsNothing);
      await tapSegment(t, 'hour');
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.times.last, const CortlandTime(0, 15));
      await type(t, '23');
      expect(host.times.last, const CortlandTime(23, 15));
    });

    testWidgets('digits fill the minute, and it stays on the last part', (t) async {
      final host = await pumpField(t);
      await tapSegment(t, 'minute');
      await type(t, '45');
      expect(host.times.last, const CortlandTime(1, 45));
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.times.last, const CortlandTime(1, 46));
    });

    testWidgets('a full month moves on to the day', (t) async {
      final host = await pumpField(t);
      await tapSegment(t, 'month');
      await type(t, '123');
      expect(host.dates.last, DateTime(2026, 12, 3));
      expect(host.times, isEmpty);
    });

    testWidgets('a day past the end of the month becomes its last day', (t) async {
      final host = await pumpField(t, date: DateTime(2026, 2, 10));
      await tapSegment(t, 'day');
      await type(t, '31');
      expect(host.dates.last, DateTime(2026, 2, 28));
    });

    testWidgets('an AM/PM key from amKeys or pmKeys sets the half of the day', (t) async {
      final host = await pumpField(t);
      await tapSegment(t, 'ampm');
      await type(t, 'p');
      expect(host.times.last, const CortlandTime(13, 15));
      await type(t, 'p');
      expect(host.times, [const CortlandTime(13, 15)]);
      await type(t, 'a');
      expect(host.times.last, const CortlandTime(1, 15));
      await type(t, 'ㅔ');
      expect(host.times.last, const CortlandTime(13, 15));
    });

    testWidgets('an hour typed on a 12-hour clock keeps the half of the day', (t) async {
      final host = await pumpField(t, time: const CortlandTime(13, 15));
      await tapSegment(t, 'hour');
      await type(t, '9');
      expect(host.times.last, const CortlandTime(21, 15));
    });

    testWidgets('the stepper buttons', (t) async {
      final host = await pumpField(t);
      await tapSegment(t, 'hour');
      await t.tap(find.byKey(const Key('dtc_step_up')));
      await t.pump();
      expect(host.times.last, const CortlandTime(2, 15));
      await t.tap(find.byKey(const Key('dtc_step_down')));
      await t.pump();
      expect(host.times.last, const CortlandTime(1, 15));
    });

    testWidgets('a tap opens the calendar; a picked day keeps it open; Esc closes it', (t) async {
      final host = await pumpField(t);
      expect(calendarPopover, findsNothing);
      await tapSegment(t, 'day');
      expect(calendarPopover, findsOneWidget);
      await t.tap(find.byKey(const Key('dtc_day_2026-11-20')));
      await t.pump();
      expect(host.dates.last, DateTime(2026, 11, 20));
      expect(calendarPopover, findsOneWidget);
      await press(t, LogicalKeyboardKey.escape);
      expect(calendarPopover, findsNothing);
    });

    testWidgets('Enter closes the calendar too', (t) async {
      await pumpField(t);
      await tapSegment(t, 'hour');
      expect(calendarPopover, findsOneWidget);
      await press(t, LogicalKeyboardKey.enter);
      expect(calendarPopover, findsNothing);
    });

    testWidgets('the now button sets the date and the time', (t) async {
      final host = await pumpField(t, date: DateTime(2020, 1, 1));
      await tapSegment(t, 'day');
      await t.tap(find.byKey(const Key('dtc_time_now')));
      await t.pump();
      expect(host.dates.last, today());
      expect(host.times, hasLength(1));
    });

    testWidgets('today and yesterday; no now button without a time', (t) async {
      final host = await pumpField(t, date: DateTime(2020, 1, 1), showTime: false);
      await tapSegment(t, 'day');
      expect(find.byKey(const Key('dtc_time_now')), findsNothing);
      expect(find.byKey(const Key('dtc_seg_hour')), findsNothing);
      await t.tap(find.byKey(const Key('dtc_today')));
      await t.pump();
      expect(host.dates.last, today());
      await t.tap(find.byKey(const Key('dtc_yesterday')));
      await t.pump();
      final d = today();
      expect(host.dates.last, DateTime(d.year, d.month, d.day - 1));
    });

    testWidgets('a time-only field has no calendar', (t) async {
      await pumpField(t, noDate: true);
      expect(find.byKey(const Key('dtc_seg_day')), findsNothing);
      await tapSegment(t, 'hour');
      expect(calendarPopover, findsNothing);
    });

    testWidgets('a missing time shows midnight', (t) async {
      await pumpField(t, time: null, use24Hour: true);
      expect(find.text('00'), findsNWidgets(2));
    });

    testWidgets('left and right move between parts and stop at the ends', (t) async {
      final host = await pumpField(t);
      await tapSegment(t, 'year');
      await press(t, LogicalKeyboardKey.arrowRight);
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.dates.last, DateTime(2026, 12, 13));
      await press(t, LogicalKeyboardKey.arrowLeft);
      await press(t, LogicalKeyboardKey.arrowLeft);
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.dates.last, DateTime(2027, 12, 13));
    });

    testWidgets('Tab goes to the next part, and out of the field from the last', (t) async {
      final host = await pumpField(t);
      await tapSegment(t, 'hour');
      await press(t, LogicalKeyboardKey.tab);
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.times.last, const CortlandTime(1, 16));
      final next = find.descendant(of: find.byKey(const Key('next')), matching: find.byType(EditableText));
      expect(t.widget<EditableText>(next).focusNode.hasFocus, isFalse);
      await press(t, LogicalKeyboardKey.tab);
      expect(t.widget<EditableText>(next).focusNode.hasFocus, isTrue);
      expect(calendarPopover, findsNothing);
    });

    testWidgets('typing with the calendar open inside a list keeps it open', (t) async {
      final host = await pumpField(t, inList: true);
      await tapSegment(t, 'minute');
      expect(calendarPopover, findsOneWidget);
      await type(t, '45');
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.times.last, const CortlandTime(1, 46));
      expect(calendarPopover, findsOneWidget);
    });

    testWidgets('showCalendar false: no calendar, keys still work', (t) async {
      final host = await pumpField(t, showCalendar: false);
      await tapSegment(t, 'day');
      expect(calendarPopover, findsNothing);
      await press(t, LogicalKeyboardKey.arrowDown);
      expect(host.dates.last, DateTime(2026, 11, 12));
    });

    testWidgets('Tab into the field selects the first part, Shift+Tab the last', (t) async {
      final host = await pumpField(t);
      await t.tap(find.byKey(const Key('next')));
      await t.pump();
      await press(t, LogicalKeyboardKey.tab);
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.dates.last, DateTime(2027, 11, 13));
      expect(host.times, isEmpty);
      await t.tap(find.byKey(const Key('next')));
      await t.pump();
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await press(t, LogicalKeyboardKey.tab);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pump();
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.times.last, const CortlandTime(1, 16));
    });

    testWidgets('English puts month name, day, year, then hour, minute, AM', (t) async {
      await pumpField(t, locale: const Locale('en'));
      double x(String name) => t.getTopLeft(find.byKey(Key('dtc_seg_$name'))).dx;
      expect(find.text('Nov'), findsOneWidget);
      expect(x('month'), lessThan(x('day')));
      expect(x('day'), lessThan(x('year')));
      expect(x('year'), lessThan(x('hour')));
      expect(x('hour'), lessThan(x('minute')));
      expect(x('minute'), lessThan(x('ampm')));
    });

    testWidgets('without onDate the date parts do nothing', (t) async {
      final host = await pumpField(t, dateEditable: false);
      await tapSegment(t, 'day');
      expect(calendarPopover, findsNothing);
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.dates, isEmpty);
      await tapSegment(t, 'minute');
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(host.times.last, const CortlandTime(1, 16));
    });

    testWidgets('an inline calendar without a time has no now button', (t) async {
      await pumpField(t, inlineCalendar: true, showTime: false);
      expect(find.byKey(const Key('dtc_today')), findsOneWidget);
      expect(find.byKey(const Key('dtc_time_now')), findsNothing);
    });

    testWidgets('an inline calendar shows below the field', (t) async {
      final host = await pumpField(t, inlineCalendar: true);
      await t.tap(find.byKey(const Key('dtc_day_2026-11-20')));
      await t.pump();
      expect(host.dates.last, DateTime(2026, 11, 20));
      expect(calendarPopover, findsNothing);
      expect(find.byKey(const Key('dtc_today')), findsOneWidget);
    });

    testWidgets('the box scales down rather than overflow a narrow space, inline calendar too', (t) async {
      await size(t, 800, 900);
      for (final inline in [false, true]) {
        await t.pumpWidget(
          app(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 120,
                child: CortlandDateTimeField(
                  date: DateTime(2026, 11, 13),
                  time: const CortlandTime(1, 15),
                  locale: const Locale('en'),
                  inlineCalendar: inline,
                  onDate: (_) {},
                ),
              ),
            ),
          ),
        );
        expect(t.takeException(), isNull);
        expect(t.getSize(find.byKey(const Key('dtc_seg_day'))).width, lessThan(40));
      }
    });

    testWidgets('draws in dark mode', (t) async {
      await size(t, 800, 900);
      await t.pumpWidget(app(const FieldHost(date: null, time: CortlandTime(9, 0)), dark: true));
      expect(t.takeException(), isNull);
    });
  });

  group('date and time field, touch', () {
    testWidgets('the date chip opens a calendar that closes on a picked day', (t) async {
      final host = await pumpField(t, style: CortlandDateTimeStyle.mobile);
      await t.tap(find.byKey(const Key('tx_date')));
      await t.pump();
      expect(calendarPopover, findsOneWidget);
      await t.tap(find.byKey(const Key('dtc_day_2026-11-20')));
      await t.pump();
      expect(host.dates, [DateTime(2026, 11, 20)]);
      expect(calendarPopover, findsNothing);
    });

    testWidgets('the time chip opens a wheel; a tap outside closes it', (t) async {
      final host = await pumpField(t, style: CortlandDateTimeStyle.mobile);
      await t.tap(find.byKey(const Key('tx_time')));
      await t.pump();
      final wheel = find.descendant(
        of: find.byKey(const Key('dtc_time_wheel')),
        matching: find.byType(CupertinoDatePicker),
      );
      expect(t.widget<CupertinoDatePicker>(wheel).use24hFormat, isFalse);
      t.widget<CupertinoDatePicker>(wheel).onDateTimeChanged(DateTime(2000, 1, 1, 9, 5));
      expect(host.times, [const CortlandTime(9, 5)]);
      await t.tapAt(const Offset(780, 880));
      await t.pump();
      expect(find.byKey(const Key('dtc_time_wheel')), findsNothing);
    });

    testWidgets('a 24-hour clock gives a 24-hour wheel', (t) async {
      await pumpField(t, style: CortlandDateTimeStyle.mobile, use24Hour: true);
      await t.tap(find.byKey(const Key('tx_time')));
      await t.pump();
      expect(t.widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker)).use24hFormat, isTrue);
    });

    testWidgets('Esc closes only the open popover', (t) async {
      await pumpField(t, style: CortlandDateTimeStyle.mobile);
      await t.tap(find.byKey(const Key('tx_time')));
      await t.pump();
      await press(t, LogicalKeyboardKey.escape);
      expect(find.byKey(const Key('dtc_time_wheel')), findsNothing);
    });

    testWidgets('an inline calendar stays open and only reports the day', (t) async {
      final host = await pumpField(t, style: CortlandDateTimeStyle.mobile, inlineCalendar: true);
      await t.tap(find.byKey(const Key('dtc_day_2026-11-20')));
      await t.pump();
      expect(host.dates, [DateTime(2026, 11, 20)]);
      expect(calendarPopover, findsNothing);
      expect(find.byKey(const Key('dtc_day_2026-11-20')), findsOneWidget);
    });

    testWidgets('opening a popover takes the focus from a text field, to lower the keyboard', (t) async {
      await pumpField(t, style: CortlandDateTimeStyle.mobile);
      final next = find.descendant(of: find.byKey(const Key('next')), matching: find.byType(EditableText));
      for (final chip in ['tx_date', 'tx_time']) {
        await t.tap(find.byKey(const Key('next')));
        await t.pump();
        expect(t.widget<EditableText>(next).focusNode.hasFocus, isTrue);
        await t.tap(find.byKey(Key(chip)));
        await t.pump();
        expect(t.widget<EditableText>(next).focusNode.hasFocus, isFalse, reason: chip);
        await t.tap(find.byKey(Key(chip)));
        await t.pump();
      }
    });

    testWidgets('without onDate the date chip does not open', (t) async {
      await pumpField(t, style: CortlandDateTimeStyle.mobile, dateEditable: false);
      await t.tap(find.byKey(const Key('tx_date')));
      await t.pump();
      expect(calendarPopover, findsNothing);
    });
  });
}

// ---------------------------------------------------------------------------
// Date range popover
// ---------------------------------------------------------------------------

class RangeResult {
  (DateTime, DateTime)? value;
  bool done = false;
}

Future<RangeResult> pumpRange(
  WidgetTester t, {
  required DateTime from,
  required DateTime to,
  CortlandDateTimeStyle style = CortlandDateTimeStyle.mobile,
  List<({String label, DateTime from, DateTime to})> quickRanges = const [],
}) async {
  await size(t, 500, 900);
  final r = RangeResult();
  await t.pumpWidget(
    app(
      Padding(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.topLeft,
          child: Builder(
            builder: (context) => CortlandButton(
              key: const Key('open'),
              onPressed: () async {
                final box = context.findRenderObject()! as RenderBox;
                r.value = await showCortlandDateRangePopover(
                  context: context,
                  anchor: box.localToGlobal(Offset.zero) & box.size,
                  from: from,
                  to: to,
                  locale: const Locale('ko'),
                  style: style,
                  today: DateTime(2026, 11, 13),
                  quickRanges: quickRanges,
                  barrierLabel: 'Dismiss',
                  applyLabel: 'Apply',
                  cancelLabel: 'Cancel',
                  pickEndLabel: 'Pick the end date',
                  daysLabel: (n) => '$n days',
                );
                r.done = true;
              },
              child: const Text('Period'),
            ),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.byKey(const Key('open')));
  await t.pumpAndSettle();
  expect(find.byKey(const Key('dtr_popover')), findsOneWidget);
  return r;
}

String? daysText(WidgetTester t) => t.widget<Text>(find.byKey(const Key('dtr_days'))).data;

Future<void> tapAndSettle(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
}

Finder segmentOf(String end, String part) =>
    find.descendant(of: find.byKey(Key(end)), matching: find.byKey(Key('dtc_seg_$part')));

void rangeTests() {
  group('date range popover', () {
    testWidgets('two days on the calendar, then apply', (t) async {
      final r = await pumpRange(t, from: DateTime(2026, 11, 1), to: DateTime(2026, 11, 13));
      expect(daysText(t), '13 days');
      expect(
        t.getTopLeft(find.byKey(const Key('dtr_popover'))).dy,
        greaterThan(t.getBottomLeft(find.byKey(const Key('open'))).dy),
      );
      await t.tap(find.byKey(const Key('dtc_cal_prev')));
      await t.pump();
      await t.tap(find.byKey(const Key('dtc_day_2026-10-05')));
      await t.pump();
      expect(daysText(t), 'Pick the end date');
      await t.tap(find.byKey(const Key('dtc_day_2026-10-20')));
      await t.pump();
      expect(daysText(t), '16 days');
      await tapAndSettle(t, 'dtr_apply');
      expect(r.done, isTrue);
      expect(r.value, (DateTime(2026, 10, 5), DateTime(2026, 10, 20)));
      expect(find.byKey(const Key('dtr_popover')), findsNothing);
    });

    testWidgets('ends given the wrong way round are swapped', (t) async {
      final r = await pumpRange(t, from: DateTime(2026, 11, 13), to: DateTime(2026, 11, 1));
      expect(daysText(t), '13 days');
      await tapAndSettle(t, 'dtr_apply');
      expect(r.value, (DateTime(2026, 11, 1), DateTime(2026, 11, 13)));
    });

    testWidgets('apply is disabled until the end is picked', (t) async {
      await pumpRange(t, from: DateTime(2026, 11, 1), to: DateTime(2026, 11, 13));
      CortlandButton apply() => t.widget<CortlandButton>(find.byKey(const Key('dtr_apply')));
      expect(apply().onPressed, isNotNull);
      await t.tap(find.byKey(const Key('dtc_day_2026-11-10')));
      await t.pump();
      expect(apply().onPressed, isNull);
      expect(find.descendant(of: find.byKey(const Key('dtr_to')), matching: find.text('—')), findsOneWidget);
    });

    testWidgets('a tapped end is the one the calendar picks, and its month shows', (t) async {
      final r = await pumpRange(t, from: DateTime(2026, 10, 1), to: DateTime(2026, 11, 13));
      expect(find.byKey(const Key('dtc_day_2026-10-15')), findsOneWidget);
      await t.tap(find.byKey(const Key('dtr_to')));
      await t.pump();
      expect(find.byKey(const Key('dtc_day_2026-10-15')), findsNothing);
      await t.tap(find.byKey(const Key('dtc_day_2026-11-20')));
      await t.pump();
      await tapAndSettle(t, 'dtr_apply');
      expect(r.value, (DateTime(2026, 10, 1), DateTime(2026, 11, 20)));
    });

    testWidgets('cancel and a tap outside give null', (t) async {
      final r = await pumpRange(t, from: DateTime(2026, 11, 1), to: DateTime(2026, 11, 13));
      await tapAndSettle(t, 'dtr_cancel');
      expect(r.done, isTrue);
      expect(r.value, isNull);
      r.done = false;
      await tapAndSettle(t, 'open');
      await t.tapAt(const Offset(480, 880));
      await t.pumpAndSettle();
      expect(r.done, isTrue);
      expect(r.value, isNull);
      expect(find.byKey(const Key('dtr_popover')), findsNothing);
    });

    testWidgets('a quick range closes with that range', (t) async {
      final r = await pumpRange(
        t,
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 13),
        quickRanges: [(label: 'Last 7 days', from: DateTime(2026, 11, 7), to: DateTime(2026, 11, 13))],
      );
      await t.tap(find.text('Last 7 days'));
      await t.pumpAndSettle();
      expect(r.value, (DateTime(2026, 11, 7), DateTime(2026, 11, 13)));
    });

    testWidgets('desktop: stepping the start past the end swaps them, and the same field keeps going', (t) async {
      final r = await pumpRange(
        t,
        from: DateTime(2026, 11, 13),
        to: DateTime(2026, 11, 13),
        style: CortlandDateTimeStyle.desktop,
      );
      await t.tap(segmentOf('dtr_from', 'day'));
      await t.pump();
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(daysText(t), '2 days');
      await press(t, LogicalKeyboardKey.arrowUp);
      expect(daysText(t), '3 days');
      await tapAndSettle(t, 'dtr_apply');
      expect(r.value, (DateTime(2026, 11, 13), DateTime(2026, 11, 15)));
    });

    for (final style in CortlandDateTimeStyle.values) {
      testWidgets('start ~ end on one line, 300 wide ($style)', (t) async {
        await pumpRange(t, from: DateTime(2026, 11, 1), to: DateTime(2026, 11, 13), style: style);
        expect(t.getSize(find.byKey(const Key('dtr_popover'))).width, 300);
        final a = t.getRect(find.byKey(const Key('dtr_from')));
        final b = t.getRect(find.byKey(const Key('dtr_to')));
        expect(a.center.dy, closeTo(b.center.dy, 0.5));
        expect(a.right, lessThan(b.left));
        expect(find.byKey(const Key('dtc_step_up')), findsNothing);
      });
    }

    testWidgets('desktop: the start field has the focus when it opens', (t) async {
      await pumpRange(t, from: DateTime(2026, 11, 1), to: DateTime(2026, 11, 13), style: CortlandDateTimeStyle.desktop);
      await t.pump();
      await press(t, LogicalKeyboardKey.arrowDown);
      expect(daysText(t), '378 days');
    });

    testWidgets('desktop: Tab into the end field makes the calendar pick the end, Shift+Tab the start', (t) async {
      final r = await pumpRange(
        t,
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 13),
        style: CortlandDateTimeStyle.desktop,
      );
      await t.pump();
      for (var i = 0; i < 3; i++) {
        await press(t, LogicalKeyboardKey.tab);
      }
      await t.tap(find.byKey(const Key('dtc_day_2026-11-20')));
      await t.pump();
      expect(daysText(t), '20 days');
      await t.tap(segmentOf('dtr_to', 'year'));
      await t.pump();
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await press(t, LogicalKeyboardKey.tab);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pump();
      await t.tap(find.byKey(const Key('dtc_day_2026-11-05')));
      await t.pump();
      expect(daysText(t), 'Pick the end date');
      expect(r.done, isFalse);
    });

    testWidgets('desktop: Enter applies, Esc cancels', (t) async {
      var r = await pumpRange(
        t,
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 13),
        style: CortlandDateTimeStyle.desktop,
      );
      await t.tap(segmentOf('dtr_to', 'day'));
      await t.pump();
      await press(t, LogicalKeyboardKey.arrowDown);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(r.value, (DateTime(2026, 11, 1), DateTime(2026, 11, 12)));

      r = await pumpRange(
        t,
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 13),
        style: CortlandDateTimeStyle.desktop,
      );
      await t.tap(segmentOf('dtr_from', 'day'));
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(r.done, isTrue);
      expect(r.value, isNull);
    });
  });
}
