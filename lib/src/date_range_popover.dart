import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'calendar.dart';
import 'date_locale.dart';
import 'date_time_field.dart';
import 'popover.dart';
import 'surface.dart';
import 'theme.dart';

/// Opens a panel below [anchor] (above it when there is no room) to pick a range of days, and returns it
/// once Apply is pressed; Cancel, a tap outside and Esc return null.
///
/// [anchor] is in the coordinates of the root navigator's overlay, usually the whole window. The top row
/// shows the two ends in [style]: a tapped end, or on the desktop a focused one, is the one the calendar
/// picks. [quickRanges] are buttons that return their range at once. [daysLabel] words the length of the
/// range, and [pickEndLabel] the line shown while the end is missing. Only the dates of [from] and [to] count.
///
/// The panel carries the key `dtr_popover`, the ends `dtr_from` and `dtr_to`, the length `dtr_days`, the
/// buttons `dtr_cancel`, `dtr_apply` and `dtr_quick_<index>`.
Future<(DateTime from, DateTime to)?> showCortlandDateRangePopover({
  required BuildContext context,
  required Rect anchor,
  required DateTime from,
  required DateTime to,
  required Locale locale,
  int firstDayOfWeek = DateTime.monday,
  CortlandDateTimeStyle style = CortlandDateTimeStyle.desktop,
  DateTime? today,
  List<({String label, DateTime from, DateTime to})> quickRanges = const [],
  required String barrierLabel,
  String? applyLabel,
  String? cancelLabel,
  String? pickEndLabel,
  String Function(int days)? daysLabel,
  String? previousMonthLabel,
  String? nextMonthLabel,
}) {
  final a = dateOnly(from), b = dateOnly(to);
  return Navigator.of(context, rootNavigator: true).push(
    _DateRangeRoute(
      anchor: anchor,
      barrierLabel: barrierLabel,
      body: _DateRangeBody(
        from: a.isAfter(b) ? b : a,
        to: a.isAfter(b) ? a : b,
        locale: locale,
        firstDayOfWeek: firstDayOfWeek,
        style: style,
        today: today,
        quickRanges: quickRanges,
        applyLabel: applyLabel,
        cancelLabel: cancelLabel,
        pickEndLabel: pickEndLabel,
        daysLabel: daysLabel,
        previousMonthLabel: previousMonthLabel,
        nextMonthLabel: nextMonthLabel,
      ),
    ),
  );
}

class _DateRangeRoute extends PopupRoute<(DateTime, DateTime)> {
  _DateRangeRoute({required this.anchor, required this.barrierLabel, required this.body});

  final Rect anchor;
  final Widget body;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 120);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final theme = CortlandTheme.of(context);
    final media = MediaQuery.of(context);
    final radius = BorderRadius.circular(theme.metrics.controlRadius + 6);
    final avoid = EdgeInsets.fromLTRB(
      math.max(media.viewInsets.left, media.viewPadding.left),
      math.max(media.viewInsets.top, media.viewPadding.top),
      math.max(media.viewInsets.right, media.viewPadding.right),
      math.max(media.viewInsets.bottom, media.viewPadding.bottom),
    );
    return SizedBox.expand(
      child: CustomSingleChildLayout(
        delegate: CortlandPopoverLayout(anchor: anchor, maxWidth: 300, avoid: avoid),
        child: FadeTransition(
          opacity: animation,
          child: DecoratedBox(
            key: const Key('dtr_popover'),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: theme.controlBorder, width: 0.5),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: CortlandSurface(color: theme.menu, child: body),
            ),
          ),
        ),
      ),
    );
  }
}

class _DateRangeBody extends StatefulWidget {
  const _DateRangeBody({
    required this.from,
    required this.to,
    required this.locale,
    required this.firstDayOfWeek,
    required this.style,
    required this.today,
    required this.quickRanges,
    required this.applyLabel,
    required this.cancelLabel,
    required this.pickEndLabel,
    required this.daysLabel,
    required this.previousMonthLabel,
    required this.nextMonthLabel,
  });

  final DateTime from;
  final DateTime to;
  final Locale locale;
  final int firstDayOfWeek;
  final CortlandDateTimeStyle style;
  final DateTime? today;
  final List<({String label, DateTime from, DateTime to})> quickRanges;
  final String? applyLabel;
  final String? cancelLabel;
  final String? pickEndLabel;
  final String Function(int days)? daysLabel;
  final String? previousMonthLabel;
  final String? nextMonthLabel;

  @override
  State<_DateRangeBody> createState() => _DateRangeBodyState();
}

class _DateRangeBodyState extends State<_DateRangeBody> {
  late DateTime _from = widget.from;
  late DateTime? _to = widget.to;

  /// Whether the calendar picks the end; otherwise the start.
  bool _endActive = false;

  /// The two desktop fields. When an edit moves the start past the end the two swap places, so that the field
  /// being edited (its focus and selected part) follows its value.
  final _fieldKeys = [GlobalKey(), GlobalKey()];
  final _fieldFocus = [FocusNode(debugLabel: 'dtr_field_a'), FocusNode(debugLabel: 'dtr_field_b')];

  /// The slot of `_fieldKeys` shown at the start.
  int _fromSlot = 0;

  /// The month the calendar shows: that of the end being picked, or of the last edit.
  late DateTime _view = _from;

  bool get _desktop => widget.style == CortlandDateTimeStyle.desktop;

  int _slotOf(bool end) => end ? 1 - _fromSlot : _fromSlot;

  @override
  void initState() {
    super.initState();
    // On the desktop the start field takes the focus, so that the arrow keys work at once.
    if (_desktop) _syncFocus();
  }

  @override
  void dispose() {
    for (final n in _fieldFocus) {
      n.dispose();
    }
    super.dispose();
  }

  /// Desktop: puts the focus on the field of the end being picked, or none when that end is missing.
  void _syncFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final node = _fieldFocus[_slotOf(_endActive)];
      if ((_endActive ? _to : _from) != null) {
        if (!node.hasFocus) node.requestFocus();
      } else {
        for (final n in _fieldFocus) {
          if (n.hasFocus) n.unfocus();
        }
      }
    });
  }

  /// A day tapped on the calendar: the start, then the end; a day before the start starts again.
  void _pick(DateTime day) {
    setState(() {
      if (!_endActive || day.isBefore(_from)) {
        _from = day;
        _to = null;
        _endActive = true;
      } else {
        _to = day;
        _endActive = false;
      }
    });
    if (_desktop) _syncFocus();
  }

  void _activate(bool end, {bool byFocus = false}) {
    final value = end ? _to : _from;
    if (_endActive != end || (value != null && value != _view)) {
      setState(() {
        _endActive = end;
        if (value != null) _view = value;
      });
    }
    if (_desktop && !byFocus) _syncFocus();
  }

  /// An end changed in a desktop field. A start after the end swaps the two.
  void _edit(bool end, DateTime v) {
    setState(() {
      var from = end ? _from : v;
      var to = end ? v : _to;
      var endActive = end;
      if (to != null && from.isAfter(to)) {
        (from, to) = (to, from);
        endActive = !end;
        _fromSlot = 1 - _fromSlot;
      }
      _from = from;
      _to = to;
      _endActive = endActive;
      _view = v;
    });
  }

  void _apply() {
    final to = _to;
    if (to != null) Navigator.of(context).pop((_from, to));
  }

  static int _days(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays + 1;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final to = _to;
    final daysText = to == null ? widget.pickEndLabel : widget.daysLabel?.call(_days(_from, to));
    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.quickRanges.isNotEmpty) ...[
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final (i, r) in widget.quickRanges.indexed)
                  CortlandButton.plain(
                    key: Key('dtr_quick_$i'),
                    onPressed: () {
                      final a = dateOnly(r.from), b = dateOnly(r.to);
                      Navigator.of(context).pop(a.isAfter(b) ? (b, a) : (a, b));
                    },
                    child: Text(r.label),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          _endsRow(context),
          const SizedBox(height: 8),
          CortlandCalendar(
            selected: _from,
            rangeTo: to,
            monthOf: _view,
            onPick: _pick,
            today: widget.today,
            locale: widget.locale,
            firstDayOfWeek: widget.firstDayOfWeek,
            previousMonthLabel: widget.previousMonthLabel,
            nextMonthLabel: widget.nextMonthLabel,
          ),
          if (daysText != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
              child: Text(
                daysText,
                key: const Key('dtr_days'),
                style: theme.small.copyWith(color: theme.secondaryText),
              ),
            ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              CortlandButton(
                key: const Key('dtr_cancel'),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(widget.cancelLabel ?? ''),
              ),
              const SizedBox(width: 8),
              CortlandButton.primary(
                key: const Key('dtr_apply'),
                onPressed: to == null ? null : _apply,
                child: Text(widget.applyLabel ?? ''),
              ),
            ],
          ),
        ],
      ),
    );
    if (!_desktop) return body;
    // Desktop: Enter applies. Esc is the route's own, which cancels.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _apply,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): _apply,
      },
      child: FocusScope(autofocus: true, child: body),
    );
  }

  /// `start ~ end` on one line; with large text it may wrap. Ends wider than their room are scaled down.
  Widget _endsRow(BuildContext context) {
    final tilde = Text('~', style: TextStyle(color: CortlandTheme.of(context).secondaryText));
    Widget fit(Widget child) => FittedBox(fit: BoxFit.scaleDown, child: child);
    final from = fit(_end(context, end: false));
    final to = fit(_end(context, end: true));
    if (MediaQuery.textScalerOf(context).scale(10) > 13) {
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [from, tilde, to],
      );
    }
    return Row(
      children: [
        Flexible(
          child: Align(alignment: Alignment.centerLeft, child: from),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: tilde),
        Flexible(
          child: Align(alignment: Alignment.centerLeft, child: to),
        ),
      ],
    );
  }

  /// One end of the top row. The end being picked has an accent border.
  Widget _end(BuildContext context, {required bool end}) {
    final theme = CortlandTheme.of(context);
    final value = end ? _to : _from;
    final active = _endActive == end;
    final key = Key(end ? 'dtr_to' : 'dtr_from');
    final style = theme.body.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

    if (_desktop && value != null) {
      final slot = _slotOf(end);
      // The end being picked is the field with the focus; Tab or a click into a field picks its end.
      return Focus(
        key: key,
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (f) {
          if (f) _activate(end, byFocus: true);
        },
        child: CortlandDateTimeField(
          key: _fieldKeys[slot],
          focusNode: _fieldFocus[slot],
          date: value,
          time: null,
          showTime: false,
          showCalendar: false,
          showStepper: false,
          locale: widget.locale,
          onDate: (v) => _edit(end, v),
        ),
      );
    }

    final text = value == null ? '—' : fieldDateFormat(intlDateLocale(widget.locale)).format(value);
    final height = MediaQuery.textScalerOf(context).scale((style.fontSize ?? 13) * (style.height ?? 1.4)) + 14;
    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: () => _activate(end),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _desktop ? null : theme.control,
          borderRadius: BorderRadius.circular(theme.metrics.controlRadius),
          border: Border.all(color: active ? theme.accent : theme.controlBorder, width: active ? 2 : 0.5),
        ),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              widthFactor: 1,
              child: Text(text, style: value == null ? style.copyWith(color: theme.secondaryText) : style),
            ),
          ),
        ),
      ),
    );
  }
}
