import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'button.dart';
import 'calendar.dart';
import 'date_locale.dart';
import 'glyphs.dart';
import 'divider.dart';
import 'popover.dart';
import 'theme.dart';

/// A time of day without seconds.
@immutable
class CortlandTime {
  const CortlandTime(this.hour, this.minute) : assert(hour >= 0 && hour < 24 && minute >= 0 && minute < 60);

  /// 0 to 23.
  final int hour;
  final int minute;

  static const midnight = CortlandTime(0, 0);

  @override
  bool operator ==(Object other) => other is CortlandTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// How a [CortlandDateTimeField] is edited.
enum CortlandDateTimeStyle {
  /// One box whose parts (year, month, day, AM/PM, hour, minute) are picked with a click and changed with the
  /// arrow keys or typed digits, with a calendar below it.
  desktop,

  /// A chip for the date, which opens a calendar, and one for the time, which opens a wheel.
  mobile,
}

/// A date, a time, or both, in [style].
///
/// [date] null shows only the time, and [showTime] false only the date; a null [time] shows midnight. A null
/// [onDate] or [onTime] leaves that half read-only. Names and order come from `package:intl` in [locale], and
/// the hour from [use24Hour]. [amKeys] and [pmKeys] are the characters that set AM and PM on the desktop, so an
/// app can add those of other keyboards. The buttons under the calendar show only for the labels given.
///
/// The parts carry the keys `dtc_seg_year`, `month`, `day`, `ampm`, `hour` and `minute`, the calendar popover
/// `dtc_calendar`, the buttons `dtc_today`, `dtc_yesterday` and `dtc_time_now`, the stepper `dtc_step_up` and
/// `dtc_step_down`, and the wheel `dtc_time_wheel`, so that tests can find them.
class CortlandDateTimeField extends StatelessWidget {
  const CortlandDateTimeField({
    super.key,
    required this.date,
    required this.time,
    this.onDate,
    this.onTime,
    this.style = CortlandDateTimeStyle.desktop,
    required this.locale,
    this.firstDayOfWeek = DateTime.monday,
    this.use24Hour = false,
    this.amKeys = const {'a'},
    this.pmKeys = const {'p'},
    this.showTime = true,
    this.showCalendar = true,
    this.showStepper = true,
    this.inlineCalendar = false,
    this.autofocus = false,
    this.focusNode,
    this.dateKey,
    this.timeKey,
    this.todayLabel,
    this.yesterdayLabel,
    this.nowLabel,
    this.previousMonthLabel,
    this.nextMonthLabel,
  }) : assert(date != null || showTime, 'Either a date or a time is required');

  final DateTime? date;
  final CortlandTime? time;

  /// Gets the date without a time.
  final ValueChanged<DateTime>? onDate;
  final ValueChanged<CortlandTime>? onTime;
  final CortlandDateTimeStyle style;
  final Locale locale;

  /// The first day of the calendar's weeks, [DateTime.monday] to [DateTime.sunday].
  final int firstDayOfWeek;
  final bool use24Hour;

  /// Lower-case characters that set AM, or PM, when typed on the desktop.
  final Set<String> amKeys;
  final Set<String> pmKeys;
  final bool showTime;

  /// False keeps the calendar closed; the keys still work.
  final bool showCalendar;

  /// False leaves out the desktop's up and down buttons; the arrow keys still work.
  final bool showStepper;

  /// Shows the calendar open below the field instead of in a popover, such as in a sheet.
  final bool inlineCalendar;
  final bool autofocus;

  /// For the desktop box, when the app moves the focus itself. The field does not dispose of it.
  final FocusNode? focusNode;

  /// On the date part and the time part (desktop) or the two chips (mobile).
  final Key? dateKey;
  final Key? timeKey;
  final String? todayLabel;
  final String? yesterdayLabel;

  /// The button that sets the date and time to now. It shows only with a time.
  final String? nowLabel;
  final String? previousMonthLabel;
  final String? nextMonthLabel;

  CortlandTime? get _time => showTime ? (time ?? CortlandTime.midnight) : null;

  Widget _calendar(ValueChanged<DateTime> onPick) => CortlandCalendar(
    selected: date!,
    onPick: onPick,
    locale: locale,
    firstDayOfWeek: firstDayOfWeek,
    previousMonthLabel: previousMonthLabel,
    nextMonthLabel: nextMonthLabel,
  );

  Widget? _quickButtons({required ValueChanged<DateTime> onDate, ValueChanged<CortlandTime>? onTime}) {
    final withNow = onTime != null && nowLabel != null;
    if (todayLabel == null && yesterdayLabel == null && !withNow) return null;
    return Wrap(
      spacing: 4,
      children: [
        if (todayLabel != null)
          CortlandButton.plain(
            key: const Key('dtc_today'),
            onPressed: () => onDate(dateOnly(DateTime.now())),
            child: Text(todayLabel!),
          ),
        if (yesterdayLabel != null)
          CortlandButton.plain(
            key: const Key('dtc_yesterday'),
            onPressed: () {
              final n = DateTime.now();
              onDate(DateTime(n.year, n.month, n.day - 1));
            },
            child: Text(yesterdayLabel!),
          ),
        if (withNow)
          CortlandButton.plain(
            key: const Key('dtc_time_now'),
            onPressed: () {
              final n = DateTime.now();
              onDate(dateOnly(n));
              onTime(CortlandTime(n.hour, n.minute));
            },
            child: Text(nowLabel!),
          ),
      ],
    );
  }

  /// The calendar with the buttons under it, in a popover.
  Widget _calendarPanel(
    ValueChanged<DateTime> onPick, {
    ValueChanged<DateTime>? onQuickDate,
    ValueChanged<CortlandTime>? onQuickTime,
  }) {
    final quick = _quickButtons(onDate: onQuickDate ?? onPick, onTime: onQuickTime);
    return Padding(
      key: const Key('dtc_calendar'),
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _calendar(onPick),
          if (quick != null) ...[
            const Padding(padding: EdgeInsets.symmetric(vertical: 4), child: CortlandDivider()),
            quick,
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final input = style == CortlandDateTimeStyle.desktop ? _DesktopField(field: this) : _TouchChips(field: this);
    final onDate = this.onDate;
    if (!inlineCalendar || date == null || onDate == null) return input;
    final quick = _quickButtons(onDate: onDate, onTime: _time == null ? null : onTime);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [input, const SizedBox(height: 8), _calendar(onDate), ?quick],
    );
  }
}

// ---------------------------------------------------------------------------
// Parts and their arithmetic
// ---------------------------------------------------------------------------

enum _Part { year, month, day, amPm, hour, minute }

const _partNames = {
  _Part.year: 'year',
  _Part.month: 'month',
  _Part.day: 'day',
  _Part.amPm: 'ampm',
  _Part.hour: 'hour',
  _Part.minute: 'minute',
};

bool _isDatePart(_Part p) => p == _Part.year || p == _Part.month || p == _Part.day;

/// A piece of a date pattern: a part with its pattern letters, or text shown as it is.
typedef _Token = ({_Part? part, String text});

/// Splits a `DateFormat` pattern such as `y. M. d.`, `MMM d, y` or `a h:mm` into parts and text.
List<_Token> _tokens(String pattern) {
  final out = <_Token>[];
  final text = StringBuffer();
  void flush() {
    if (text.isNotEmpty) out.add((part: null, text: text.toString()));
    text.clear();
  }

  var i = 0;
  while (i < pattern.length) {
    final c = pattern[i];
    if (c == "'") {
      final end = pattern.indexOf("'", i + 1);
      if (end == i + 1) {
        text.write("'");
        i += 2;
        continue;
      }
      text.write(pattern.substring(i + 1, end < 0 ? pattern.length : end));
      i = end < 0 ? pattern.length : end + 1;
      continue;
    }
    if (RegExp(r'[A-Za-z]').hasMatch(c)) {
      var j = i;
      while (j < pattern.length && pattern[j] == c) {
        j++;
      }
      final part = switch (c) {
        'y' => _Part.year,
        'M' || 'L' => _Part.month,
        'd' => _Part.day,
        'a' => _Part.amPm,
        'h' || 'H' || 'k' || 'K' => _Part.hour,
        'm' => _Part.minute,
        _ => null,
      };
      if (part != null) {
        flush();
        out.add((part: part, text: pattern.substring(i, j)));
      }
      i = j;
      continue;
    }
    text.write(c);
    i++;
  }
  flush();
  return out;
}

int _daysIn(int year, int month) => DateTime.utc(year, month + 1, 0).day;

/// A date with [year], [month] and [day], the day pulled back to the month's last.
DateTime _dateOf(int year, int month, int day) {
  final last = _daysIn(year, month);
  return DateTime(year, month, day > last ? last : day);
}

/// Steps one part of a date by [delta] without carrying into the others.
DateTime _stepDate(DateTime d, _Part part, int delta) => switch (part) {
  _Part.year => _dateOf(d.year + delta, d.month, d.day),
  _Part.month => _dateOf(d.year, (d.month - 1 + delta) % 12 + 1, d.day),
  _ => DateTime(d.year, d.month, (d.day - 1 + delta) % _daysIn(d.year, d.month) + 1),
};

/// Steps one part of a time by [delta] without carrying: minutes 0 to 59, hours 0 to 23 or, on a 12-hour
/// clock, 1 to 12 in the same half of the day, and AM/PM by twelve hours.
CortlandTime _stepTime(CortlandTime t, _Part part, int delta, {required bool use24Hour}) {
  switch (part) {
    case _Part.minute:
      return CortlandTime(t.hour, (t.minute + delta) % 60);
    case _Part.amPm:
      return CortlandTime((t.hour + 12) % 24, t.minute);
    default:
      if (use24Hour) return CortlandTime((t.hour + delta) % 24, t.minute);
      final pm = t.hour >= 12;
      final next = (t.hour % 12 + delta) % 12;
      return CortlandTime(next + (pm ? 12 : 0), t.minute);
  }
}

typedef _DigitEntry = ({String buffer, int? value, bool advance});

/// The result of typing one [digit] into [part] after [buffer]: the value so far, and whether the part is full.
_DigitEntry _typeDigit(_Part part, String buffer, String digit, {required bool use24Hour}) {
  final candidate = buffer + digit;
  if (part == _Part.year) {
    if (candidate.length >= 4) return (buffer: '', value: int.parse(candidate), advance: true);
    return (buffer: candidate, value: null, advance: false);
  }
  final (min, max) = switch (part) {
    _Part.month => (1, 12),
    _Part.day => (1, 31),
    _Part.hour => use24Hour ? (0, 23) : (1, 12),
    _ => (0, 59),
  };
  // The smallest first digit that no second digit can follow.
  final full = switch (part) {
    _Part.month => 2,
    _Part.day => 4,
    _Part.hour => use24Hour ? 3 : 2,
    _ => 6,
  };
  _DigitEntry one(String d) {
    final v = int.parse(d);
    if (v < min || v > max) return (buffer: d, value: null, advance: false);
    if (v >= full) return (buffer: '', value: v, advance: true);
    return (buffer: d, value: v, advance: false);
  }

  if (buffer.isEmpty) return one(digit);
  final v = int.parse(candidate);
  if (v >= min && v <= max) return (buffer: '', value: v, advance: true);
  return one(digit);
}

TextStyle _figures(CortlandThemeData theme) => theme.body.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

/// One line of [style] with 7 above and below: the height of the box and the chips.
double _lineHeight(BuildContext context, TextStyle style) =>
    MediaQuery.textScalerOf(context).scale((style.fontSize ?? 13) * (style.height ?? 1.4)) + 14;

// ---------------------------------------------------------------------------
// Desktop
// ---------------------------------------------------------------------------

class _DesktopField extends StatefulWidget {
  const _DesktopField({required this.field});

  final CortlandDateTimeField field;

  @override
  State<_DesktopField> createState() => _DesktopFieldState();
}

class _DesktopFieldState extends State<_DesktopField> {
  final _ownFocus = FocusNode(debugLabel: 'CortlandDateTimeField');
  FocusNode get _focus => widget.field.focusNode ?? _ownFocus;
  bool _focused = false;
  bool _open = false;

  /// The selected part; null while the field has no focus.
  _Part? _selected;

  /// Digits typed into the selected part so far.
  String _buffer = '';

  /// Values sent but not yet built back by the parent, for keys typed in quick succession.
  DateTime? _sentDate;
  CortlandTime? _sentTime;

  /// The editable parts, in the order of the last build.
  List<_Part> _order = const [];

  CortlandDateTimeField get _f => widget.field;
  DateTime? get _date => _sentDate ?? _f.date;
  CortlandTime? get _time => _sentTime ?? _f._time;

  bool get _canCalendar => _f.showCalendar && !_f.inlineCalendar && _f.date != null && _f.onDate != null;

  @override
  void didUpdateWidget(_DesktopField old) {
    super.didUpdateWidget(old);
    _sentDate = null;
    _sentTime = null;
  }

  @override
  void dispose() {
    _ownFocus.dispose();
    super.dispose();
  }

  void _setDate(DateTime v) {
    v = dateOnly(v);
    if (v == _date) return;
    _sentDate = v;
    _f.onDate?.call(v);
  }

  void _setTime(CortlandTime v) {
    if (v == _time) return;
    _sentTime = v;
    _f.onTime?.call(v);
  }

  void _onFocusChange(bool focused) {
    setState(() {
      _focused = focused;
      _buffer = '';
      if (focused) {
        // Shift+Tab selects the last part, anything else the first. A tap on a part has chosen it already.
        _selected ??= _order.isEmpty
            ? null
            : HardwareKeyboard.instance.isShiftPressed
            ? _order.last
            : _order.first;
      } else {
        _selected = null;
      }
    });
  }

  void _select(_Part part, {bool openCalendar = false}) {
    if (!_order.contains(part)) return;
    setState(() {
      if (_selected != part) _buffer = '';
      _selected = part;
      if (openCalendar && _canCalendar) _open = true;
    });
    if (!_focus.hasFocus) _focus.requestFocus();
  }

  void _close() {
    if (_open) setState(() => _open = false);
  }

  void _move(int delta) {
    final i = _order.indexOf(_selected ?? _order.first);
    setState(() {
      _selected = _order[(i + delta).clamp(0, _order.length - 1)];
      _buffer = '';
    });
  }

  void _step(int delta) {
    if (_order.isEmpty) return;
    final part = _selected ?? (_order.contains(_Part.day) ? _Part.day : _order.first);
    if (_selected == null) _select(part);
    setState(() => _buffer = '');
    if (_isDatePart(part)) {
      final d = _date;
      if (d != null) _setDate(_stepDate(d, part, delta));
    } else {
      final t = _time;
      if (t != null) _setTime(_stepTime(t, part, delta, use24Hour: _f.use24Hour));
    }
  }

  void _typeDigitKey(String digit) {
    final part = _selected;
    if (part == null || part == _Part.amPm) return;
    final use24Hour = _f.use24Hour;
    final r = _typeDigit(part, _buffer, digit, use24Hour: use24Hour);
    setState(() => _buffer = r.buffer);
    final v = r.value;
    if (v != null) {
      final d = _date;
      final t = _time;
      switch (part) {
        case _Part.year:
          if (d != null) _setDate(_dateOf(v, d.month, d.day));
        case _Part.month:
          if (d != null) _setDate(_dateOf(d.year, v, d.day));
        case _Part.day:
          if (d != null) _setDate(_dateOf(d.year, d.month, v));
        case _Part.hour:
          if (t != null) _setTime(CortlandTime(use24Hour ? v : v % 12 + (t.hour >= 12 ? 12 : 0), t.minute));
        case _Part.minute:
          if (t != null) _setTime(CortlandTime(t.hour, v));
        case _Part.amPm:
          break;
      }
    }
    if (r.advance) {
      final i = _order.indexOf(part);
      if (i >= 0 && i < _order.length - 1) _move(1);
    }
  }

  void _setHalf(bool pm) {
    final t = _time;
    if (t == null || _f.use24Hour) return;
    _setTime(CortlandTime(t.hour % 12 + (pm ? 12 : 0), t.minute));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (_order.isEmpty) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowDown) {
      _step(key == LogicalKeyboardKey.arrowUp ? 1 : -1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowRight) {
      _move(key == LogicalKeyboardKey.arrowLeft ? -1 : 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.tab) {
      final back = HardwareKeyboard.instance.isShiftPressed;
      final i = _order.indexOf(_selected ?? _order.first);
      if (back ? i <= 0 : i >= _order.length - 1) {
        // At the last part the focus leaves for the next field.
        _close();
        return KeyEventResult.ignored;
      }
      _move(back ? -1 : 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      if (!_open) return KeyEventResult.ignored;
      _close();
      return KeyEventResult.handled;
    }
    final ch = event.character?.toLowerCase();
    if (ch == null || ch.isEmpty) return KeyEventResult.ignored;
    if (RegExp(r'^[0-9]$').hasMatch(ch)) {
      _typeDigitKey(ch);
      return KeyEventResult.handled;
    }
    if (_order.contains(_Part.amPm) && (_f.amKeys.contains(ch) || _f.pmKeys.contains(ch))) {
      _setHalf(_f.pmKeys.contains(ch));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _pickDay(DateTime d) {
    _setDate(d);
    _select(_Part.day);
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final locale = intlDateLocale(_f.locale);
    final date = _f.date;
    final time = _f._time;
    final day = date ?? DateTime(2000);
    final shown = DateTime(day.year, day.month, day.day, time?.hour ?? 0, time?.minute ?? 0);
    final dateTokens = date == null ? const <_Token>[] : _tokens(fieldDateFormat(locale).pattern!);
    final timeTokens = time == null
        ? const <_Token>[]
        : _tokens((_f.use24Hour ? DateFormat.Hm(locale) : DateFormat.jm(locale)).pattern!);
    _order = [
      if (_f.onDate != null)
        for (final t in dateTokens)
          if (t.part != null) t.part!,
      if (_f.onTime != null)
        for (final t in timeTokens)
          if (t.part != null) t.part!,
    ];
    if (_selected != null && !_order.contains(_selected)) {
      _selected = _selected == _Part.amPm && _order.contains(_Part.hour)
          ? _Part.hour
          : _order.isEmpty
          ? null
          : _order.first;
    }

    final style = _figures(theme);
    final height = _lineHeight(context, style);

    Widget segment(_Token t) {
      final part = t.part!;
      final selected = _focused && _selected == part;
      final text = part == _Part.year && selected && _buffer.isNotEmpty
          ? _buffer
          : DateFormat(t.text, locale).format(shown);
      return GestureDetector(
        key: Key('dtc_seg_${_partNames[part]}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(part, openCalendar: true),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(color: selected ? theme.accent : null, borderRadius: BorderRadius.circular(4)),
          child: Text(text, style: selected ? style.copyWith(color: theme.onAccent) : style),
        ),
      );
    }

    Widget group(List<_Token> tokens, Key? key, {required bool enabled}) {
      final first = tokens.firstWhere((t) => t.part != null).part!;
      final row = GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: () => _select(first, openCalendar: true),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final t in tokens)
              if (t.part != null) segment(t) else Text(t.text, style: style),
          ],
        ),
      );
      return enabled ? row : Opacity(opacity: 0.5, child: row);
    }

    Widget stepButton(Key key, Glyph glyph, int delta) => Expanded(
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: () => _step(delta),
        child: Center(child: GlyphIcon(glyph, color: theme.secondaryText, size: 9)),
      ),
    );

    final active = _focused || _open;
    final box = Focus(
      focusNode: _focus,
      autofocus: _f.autofocus,
      canRequestFocus: _order.isNotEmpty,
      onFocusChange: _onFocusChange,
      onKeyEvent: _onKey,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: theme.content,
          borderRadius: BorderRadius.circular(theme.metrics.controlRadius),
          border: Border.all(color: active ? theme.accent : theme.controlBorder, width: active ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 8),
            if (dateTokens.isNotEmpty) group(dateTokens, _f.dateKey, enabled: _f.onDate != null),
            if (dateTokens.isNotEmpty && timeTokens.isNotEmpty) Text(' ', style: style),
            if (timeTokens.isNotEmpty) group(timeTokens, _f.timeKey, enabled: _f.onTime != null),
            SizedBox(width: _f.showStepper ? 4 : 8),
            if (_f.showStepper)
              SizedBox(
                width: 28,
                child: Column(
                  children: [
                    stepButton(const Key('dtc_step_up'), Glyph.up, 1),
                    stepButton(const Key('dtc_step_down'), Glyph.down, -1),
                  ],
                ),
              ),
          ],
        ),
      ),
    );

    // The box is as wide as its text, and scales down where there is less room, such as with large text.
    final fitted = FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: box);
    if (!_canCalendar) return fitted;
    return CortlandPopover(
      open: _open,
      onClose: _close,
      // The box keeps the focus while the calendar is open: Tab from the last part goes on to the next field,
      // not into the calendar that is about to close.
      popover: ExcludeFocusTraversal(
        child: _f._calendarPanel(_pickDay, onQuickDate: _setDate, onQuickTime: time == null ? null : _setTime),
      ),
      child: fitted,
    );
  }
}

// ---------------------------------------------------------------------------
// Touch
// ---------------------------------------------------------------------------

enum _Open { none, date, time }

class _TouchChips extends StatefulWidget {
  const _TouchChips({required this.field});

  final CortlandDateTimeField field;

  @override
  State<_TouchChips> createState() => _TouchChipsState();
}

class _TouchChipsState extends State<_TouchChips> {
  _Open _open = _Open.none;

  CortlandDateTimeField get _f => widget.field;

  void _toggle(_Open which) {
    final opening = _open != which;
    // Take the focus from a text field so that the keyboard goes down and leaves the popover in view.
    if (opening) FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _open = opening ? which : _Open.none);
  }

  void _close() {
    if (_open != _Open.none) setState(() => _open = _Open.none);
  }

  void _pickDate(DateTime d) {
    _f.onDate?.call(dateOnly(d));
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final locale = intlDateLocale(_f.locale);
    final date = _f.date;
    final time = _f._time;
    final style = _figures(theme);
    final height = _lineHeight(context, style);

    Widget chip(Key? key, String text, bool selected, VoidCallback? onTap) {
      final box = GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? theme.accent.withValues(alpha: 0.15) : theme.control,
            borderRadius: BorderRadius.circular(theme.metrics.controlRadius),
            border: Border.all(color: selected ? theme.accent : theme.controlBorder, width: 0.5),
          ),
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                widthFactor: 1,
                child: Text(text, style: selected ? style.copyWith(color: theme.accent) : style),
              ),
            ),
          ),
        ),
      );
      return onTap == null ? Opacity(opacity: 0.5, child: box) : box;
    }

    // The popover takes the focus so that Esc closes only it, and not a panel around the field.
    Widget escCloses(Widget popover) => Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
          _close();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: popover,
    );

    Widget dateChip(DateTime date) {
      final text = fieldDateFormat(locale).format(date);
      // With the calendar open below, the chip only shows the date.
      if (_f.inlineCalendar) return chip(_f.dateKey, text, false, _f.onDate == null ? null : () {});
      final c = chip(_f.dateKey, text, _open == _Open.date, _f.onDate == null ? null : () => _toggle(_Open.date));
      if (_f.onDate == null) return c;
      return CortlandPopover(
        open: _open == _Open.date,
        onClose: _close,
        popover: escCloses(
          _f._calendarPanel(
            _pickDate,
            onQuickTime: time == null || _f.onTime == null
                ? null
                : (t) {
                    _f.onTime!(t);
                    _close();
                  },
          ),
        ),
        child: c,
      );
    }

    Widget timeChip(CortlandTime time) {
      final onTime = _f.onTime;
      final text = (_f.use24Hour ? DateFormat.Hm(locale) : DateFormat.jm(locale)).format(
        DateTime(2000, 1, 1, time.hour, time.minute),
      );
      final c = chip(_f.timeKey, text, _open == _Open.time, onTime == null ? null : () => _toggle(_Open.time));
      if (onTime == null) return c;
      return CortlandPopover(
        open: _open == _Open.time,
        onClose: _close,
        popover: escCloses(
          SizedBox(
            key: const Key('dtc_time_wheel'),
            height: 216,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: theme.brightness,
                textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: TextStyle(fontSize: 21, color: theme.text)),
              ),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                use24hFormat: _f.use24Hour,
                initialDateTime: DateTime(2000, 1, 1, time.hour, time.minute),
                onDateTimeChanged: (v) => onTime(CortlandTime(v.hour, v.minute)),
              ),
            ),
          ),
        ),
        child: c,
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [if (date != null) dateChip(date), if (time != null) timeChip(time)],
    );
  }
}
