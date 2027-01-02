import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'button.dart';
import 'icon_button.dart';
import 'theme.dart';

/// A month of days to pick one from, or to show a range from [selected] to [rangeTo]. Only the date of each
/// [DateTime] counts; the time is ignored.
///
/// Month and day names come from `package:intl` in [locale]. The app loads intl's date data for its languages
/// (flutter_localizations does); a language without it falls back to English. Sundays are in the danger color.
/// Each day carries the key `dtc_day_yyyy-MM-dd`, and the month buttons `dtc_cal_prev`, `dtc_cal_this` and
/// `dtc_cal_next`, so that tests can find them.
class CortlandCalendar extends StatefulWidget {
  const CortlandCalendar({
    super.key,
    required this.selected,
    this.rangeTo,
    required this.onPick,
    this.today,
    this.monthOf,
    required this.locale,
    this.firstDayOfWeek = DateTime.monday,
    required this.previousMonthLabel,
    required this.nextMonthLabel,
  });

  final DateTime selected;

  /// The other end of a range, before or after [selected].
  final DateTime? rangeTo;
  final ValueChanged<DateTime> onPick;

  /// Defaults to now.
  final DateTime? today;

  /// When this changes, the calendar shows its month, such as the end of a range being picked. A new
  /// [selected] shows its month too.
  final DateTime? monthOf;
  final Locale locale;

  /// [DateTime.monday] to [DateTime.sunday].
  final int firstDayOfWeek;

  /// Read by screen readers for the month buttons.
  final String previousMonthLabel;
  final String nextMonthLabel;

  @override
  State<CortlandCalendar> createState() => _CortlandCalendarState();
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class _CortlandCalendarState extends State<CortlandCalendar> {
  late DateTime _month = _monthOf(widget.monthOf ?? widget.selected);

  static DateTime _monthOf(DateTime d) => DateTime(d.year, d.month);

  @override
  void didUpdateWidget(CortlandCalendar old) {
    super.didUpdateWidget(old);
    if (_day(old.selected) != _day(widget.selected)) _month = _monthOf(widget.selected);
    final m = widget.monthOf;
    if (m != null && (old.monthOf == null || _day(m) != _day(old.monthOf!))) _month = _monthOf(m);
  }

  void _go(DateTime m) => setState(() => _month = DateTime(m.year, m.month));

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final locale = Intl.verifiedLocale(
      widget.locale.toLanguageTag().replaceAll('-', '_'),
      DateFormat.localeExists,
      onFailure: (_) => 'en_US',
    );
    final today = _day(widget.today ?? DateTime.now());
    final first = DateTime(_month.year, _month.month);
    final lead = (first.weekday - widget.firstDayOfWeek) % 7;
    final start = DateTime(first.year, first.month, 1 - lead);
    final a = _day(widget.selected);
    final b = widget.rangeTo == null ? null : _day(widget.rangeTo!);
    final lo = b == null || !b.isBefore(a) ? a : b;
    final hi = b == null ? null : (b.isBefore(a) ? a : b);
    final band = theme.accent.withValues(alpha: 0.22);
    const clear = Color(0x00000000);

    Widget cell(DateTime d) {
      final inMonth = d.month == _month.month;
      final isEnd = d == lo || d == hi;
      final between = hi != null && d.isAfter(lo) && d.isBefore(hi);
      var text = d.weekday == DateTime.sunday ? theme.danger : theme.text;
      if (!inMonth) text = text.withValues(alpha: 0.4);
      if (isEnd) text = theme.onAccent;
      final banded = hi != null && lo != hi && (isEnd || between);
      return Expanded(
        child: GestureDetector(
          key: Key('dtc_day_${_iso(d)}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onPick(d),
          child: SizedBox(
            height: 32,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (banded)
                  Positioned.fill(
                    child: Row(
                      children: [
                        Expanded(child: ColoredBox(color: d == lo ? clear : band)),
                        Expanded(child: ColoredBox(color: d == hi ? clear : band)),
                      ],
                    ),
                  ),
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isEnd ? theme.accent : null,
                    border: d == today ? Border.all(color: theme.accent, width: 1.5) : null,
                  ),
                  child: Text('${d.day}', style: TextStyle(color: text, fontSize: 13)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            CortlandIconButton(
              key: const Key('dtc_cal_prev'),
              icon: const Icon(CupertinoIcons.chevron_left),
              tooltip: widget.previousMonthLabel,
              onPressed: () => _go(DateTime(_month.year, _month.month - 1)),
            ),
            Expanded(
              child: CortlandButton.plain(
                key: const Key('dtc_cal_this'),
                onPressed: () => _go(_monthOf(widget.selected)),
                child: Text(DateFormat.yMMMM(locale).format(_month)),
              ),
            ),
            CortlandIconButton(
              key: const Key('dtc_cal_next'),
              icon: const Icon(CupertinoIcons.chevron_right),
              tooltip: widget.nextMonthLabel,
              onPressed: () => _go(DateTime(_month.year, _month.month + 1)),
            ),
          ],
        ),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(
                    DateFormat.E(locale).format(DateTime(start.year, start.month, start.day + i)),
                    style: TextStyle(
                      fontSize: 12,
                      color: DateTime(start.year, start.month, start.day + i).weekday == DateTime.sunday
                          ? theme.danger
                          : theme.secondaryText,
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var w = 0; w < 6; w++)
          Row(children: [for (var i = 0; i < 7; i++) cell(DateTime(start.year, start.month, start.day + w * 7 + i))]),
      ],
    );
  }
}
