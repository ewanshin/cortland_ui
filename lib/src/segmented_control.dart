import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'theme.dart';

/// Picks one of a few choices that are all visible. For many choices, use a combo box.
///
/// The segments are equally wide. They fill a given width, or else fit the widest label.
/// The left and right arrow keys move the selection. Disabled when [onChanged] is null.
class CortlandSegmentedControl<T> extends StatefulWidget {
  const CortlandSegmentedControl({
    super.key,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.focusNode,
    this.itemKey,
  });

  /// Nothing is selected when null or not in [items].
  final T? value;
  final List<T> items;
  final String Function(T item) itemLabel;
  final ValueChanged<T>? onChanged;
  final FocusNode? focusNode;

  /// Gives each segment a key, for tests.
  final Key? Function(T item)? itemKey;

  @override
  State<CortlandSegmentedControl<T>> createState() => _CortlandSegmentedControlState<T>();
}

class _CortlandSegmentedControlState<T> extends State<CortlandSegmentedControl<T>> {
  bool _focused = false;

  bool get _enabled => widget.onChanged != null;

  void _pick(T item) {
    if (item != widget.value) widget.onChanged?.call(item);
  }

  void _move(int step) {
    final value = widget.value;
    final index = value == null ? -1 : widget.items.indexOf(value);
    final next = index < 0 ? (step > 0 ? 0 : widget.items.length - 1) : index + step;
    if (next >= 0 && next < widget.items.length) _pick(widget.items[next]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final metrics = theme.metrics;
    final forward = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    return CallbackShortcuts(
      bindings: {
        if (_enabled) const SingleActivator(LogicalKeyboardKey.arrowRight): () => _move(forward),
        if (_enabled) const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _move(-forward),
      },
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        child: Opacity(
          opacity: _enabled ? 1 : 0.4,
          child: FocusRing(
            visible: _enabled && _focused,
            color: theme.accent,
            radius: metrics.controlRadius,
            child: Container(
              constraints: BoxConstraints(minHeight: metrics.controlHeight),
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: theme.selection,
                borderRadius: BorderRadius.circular(metrics.controlRadius),
              ),
              child: IntrinsicWidth(
                child: Row(children: [for (final item in widget.items) Expanded(child: _segment(theme, item))]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _segment(CortlandThemeData theme, T item) {
    final selected = item == widget.value;
    // In dark mode the control colors are too close to the track to show which segment is picked.
    final fill = _segmentFill(theme);
    final onTap = _enabled ? () => _pick(item) : null;
    return MergeSemantics(
      key: widget.itemKey?.call(item),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        enabled: _enabled,
        onTap: onTap,
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            constraints: BoxConstraints(minHeight: theme.metrics.controlHeight - 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
            decoration: BoxDecoration(
              color: selected ? fill : fill.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(theme.metrics.controlRadius - 2),
              boxShadow: [
                if (selected) const BoxShadow(color: Color(0x26000000), blurRadius: 2, offset: Offset(0, 0.5)),
              ],
            ),
            child: Center(
              heightFactor: 1,
              child: Text(
                widget.itemLabel(item),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.body.copyWith(fontWeight: selected ? FontWeight.w500 : FontWeight.w400),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The color of the picked segment. Dark mode lightens it, so that it stands out from the track.
Color _segmentFill(CortlandThemeData theme) =>
    theme.brightness == Brightness.dark ? Color.lerp(theme.controlPressed, theme.text, 0.12)! : theme.control;
