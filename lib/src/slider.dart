import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'theme.dart';

/// Picks a number from a range by dragging. The arrow keys work too. Disabled when [onChanged] is null.
class CortlandSlider extends StatefulWidget {
  const CortlandSlider({
    super.key,
    required this.value,
    this.min = 0,
    this.max = 1,
    this.divisions,
    required this.onChanged,
    this.semanticLabel,
  }) : assert(min < max),
       assert(divisions == null || divisions > 0);

  final double value;
  final double min;
  final double max;

  /// The number of steps from [min] to [max]. Null allows every value.
  final int? divisions;
  final ValueChanged<double>? onChanged;
  final String? semanticLabel;

  @override
  State<CortlandSlider> createState() => _CortlandSliderState();
}

class _CortlandSliderState extends State<CortlandSlider> {
  bool _focused = false;

  double get _range => widget.max - widget.min;
  double get _step => _range / (widget.divisions ?? 20);

  double _snap(double value) {
    final inside = value.clamp(widget.min, widget.max);
    if (widget.divisions == null) return inside;
    return widget.min + ((inside - widget.min) / _step).roundToDouble() * _step;
  }

  void _set(double value) {
    final next = _snap(value);
    if (next != widget.value) widget.onChanged?.call(next);
  }

  void _stepBy(int steps) => _set(widget.value + steps * _step);

  String _text(double value) => widget.divisions != null && value == value.roundToDouble()
      ? '${value.round()}'
      : '${((value - widget.min) / _range * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final enabled = widget.onChanged != null;
    final thumb = theme.metrics.switchSize.height - 4;
    final share = ((widget.value - widget.min) / _range).clamp(0.0, 1.0);
    return Semantics(
      container: true,
      slider: true,
      enabled: enabled,
      label: widget.semanticLabel,
      value: _text(widget.value),
      increasedValue: _text(_snap(widget.value + _step)),
      decreasedValue: _text(_snap(widget.value - _step)),
      onIncrease: enabled ? () => _stepBy(1) : null,
      onDecrease: enabled ? () => _stepBy(-1) : null,
      child: FocusableActionDetector(
        enabled: enabled,
        includeFocusSemantics: false,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowRight): _StepIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowUp): _StepIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _StepIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowDown): _StepIntent(-1),
        },
        actions: {_StepIntent: CallbackAction<_StepIntent>(onInvoke: (intent) => _stepBy(intent.steps))},
        child: LayoutBuilder(
          builder: (context, size) {
            final track = size.maxWidth - thumb;
            void moveTo(Offset at) => _set(widget.min + (at.dx - thumb / 2) / track * _range);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTapDown: enabled ? (details) => moveTo(details.localPosition) : null,
              onHorizontalDragUpdate: enabled ? (details) => moveTo(details.localPosition) : null,
              child: Opacity(
                opacity: enabled ? 1 : 0.4,
                child: SizedBox(
                  height: theme.metrics.controlHeight,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      _bar(theme.switchOff, null),
                      _bar(theme.accent, share * track + thumb / 2),
                      Positioned(
                        left: share * track,
                        child: FocusRing(
                          visible: _focused,
                          color: theme.accent,
                          radius: thumb / 2,
                          child: Container(
                            width: thumb,
                            height: thumb,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFFFFF),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 1)),
                                BoxShadow(color: Color(0x1A000000), spreadRadius: 0.5),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static Widget _bar(Color color, double? width) => Container(
    width: width ?? double.infinity,
    height: 4,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
  );
}

class _StepIntent extends Intent {
  const _StepIntent(this.steps);
  final int steps;
}
