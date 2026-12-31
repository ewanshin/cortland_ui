import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'icon_button.dart';
import 'theme.dart';

/// An entry of [showCortlandMenu]: a [CortlandMenuItem] or a [CortlandMenuDivider].
sealed class CortlandMenuEntry<T> {
  const CortlandMenuEntry();
}

class CortlandMenuItem<T> extends CortlandMenuEntry<T> {
  const CortlandMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.enabled = true,
    this.destructive = false,
  });

  /// What [showCortlandMenu] completes with.
  final T value;
  final String label;
  final Widget? icon;
  final bool enabled;

  /// For actions that are hard to undo, such as delete.
  final bool destructive;
}

class CortlandMenuDivider extends CortlandMenuEntry<Never> {
  const CortlandMenuDivider();
}

/// Shows a menu at a [position] of the window, usually where the user clicked with the right button.
///
/// Completes with the value of the picked item, or with null when the menu is closed by Esc or a click outside.
Future<T?> showCortlandMenu<T>({
  required BuildContext context,
  required Offset position,
  required List<CortlandMenuEntry<T>> items,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push<T>(
    _MenuRoute<T>(
      position: position,
      items: items,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
    ),
  );
}

/// An icon that opens a menu below it.
class CortlandMenuButton<T> extends StatelessWidget {
  const CortlandMenuButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.items,
    required this.onSelected,
    this.small = false,
  });

  final Widget icon;

  /// Also what screen readers call the button.
  final String tooltip;
  final List<CortlandMenuEntry<T>> items;

  /// Disabled when null.
  final ValueChanged<T>? onSelected;
  final bool small;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final position = box.localToGlobal(Offset(0, box.size.height + 2));
    final value = await showCortlandMenu<T>(context: context, position: position, items: items);
    if (value != null) onSelected?.call(value);
  }

  @override
  Widget build(BuildContext context) => CortlandIconButton(
    icon: icon,
    tooltip: tooltip,
    small: small,
    onPressed: onSelected == null ? null : () => _open(context),
  );
}

class _MenuRoute<T> extends PopupRoute<T> {
  _MenuRoute({required this.position, required this.items, required this.themes});

  final Offset position;
  final List<CortlandMenuEntry<T>> items;
  final CapturedThemes themes;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => null;
  @override
  Duration get transitionDuration => Duration.zero;
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 100);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      CustomSingleChildLayout(
        delegate: _MenuLayout(position, MediaQuery.paddingOf(context)),
        child: themes.wrap(FadeTransition(opacity: animation, child: _Menu<T>(items))),
      );
}

class _MenuLayout extends SingleChildLayoutDelegate {
  const _MenuLayout(this.position, this.safe);

  static const _margin = 8.0;
  final Offset position;
  final EdgeInsets safe;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(constraints.biggest).deflate(const EdgeInsets.all(_margin) + safe);

  @override
  Offset getPositionForChild(Size size, Size child) {
    // Opens to the other side where the window ends.
    double place(double at, double length, double window, double before, double after) {
      final start = at + length > window - _margin - after ? at - length : at;
      final last = window - _margin - after - length;
      return start.clamp(_margin + before, math.max(_margin + before, last));
    }

    return Offset(
      place(position.dx, child.width, size.width, safe.left, safe.right),
      place(position.dy, child.height, size.height, safe.top, safe.bottom),
    );
  }

  @override
  bool shouldRelayout(_MenuLayout oldDelegate) => position != oldDelegate.position || safe != oldDelegate.safe;
}

class _Menu<T> extends StatefulWidget {
  const _Menu(this.items);

  final List<CortlandMenuEntry<T>> items;

  @override
  State<_Menu<T>> createState() => _MenuState<T>();
}

class _MenuState<T> extends State<_Menu<T>> {
  int _highlighted = -1;

  bool _isPickable(int index) => switch (widget.items[index]) {
    CortlandMenuItem(:final enabled) => enabled,
    CortlandMenuDivider() => false,
  };

  /// Goes to the next item that can be picked, and around at the ends.
  void _step(int by) {
    final count = widget.items.length;
    var index = _highlighted < 0 && by < 0 ? count : _highlighted;
    for (var i = 0; i < count; i++) {
      index = (index + by) % count;
      if (_isPickable(index)) return setState(() => _highlighted = index);
    }
  }

  void _pick(int index) {
    if (_isPickable(index)) Navigator.pop(context, (widget.items[index] as CortlandMenuItem<T>).value);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _step(1);
      case LogicalKeyboardKey.arrowUp:
        _step(-1);
      case LogicalKeyboardKey.home:
        _highlighted = -1;
        _step(1);
      case LogicalKeyboardKey.end:
        _highlighted = -1;
        _step(-1);
      case LogicalKeyboardKey.escape || LogicalKeyboardKey.tab:
        Navigator.pop(context);
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter || LogicalKeyboardKey.space:
        if (event is KeyDownEvent && _highlighted >= 0) _pick(_highlighted);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.menu,
            borderRadius: BorderRadius.circular(theme.metrics.controlRadius + 3),
            border: Border.all(color: theme.controlBorder, width: 0.5),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 6))],
          ),
          child: IntrinsicWidth(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, entry) in widget.items.indexed)
                    switch (entry) {
                      CortlandMenuDivider() => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        child: SizedBox(height: 1, child: ColoredBox(color: theme.separator)),
                      ),
                      final CortlandMenuItem<T> item => _item(theme, index, item),
                    },
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(CortlandThemeData theme, int index, CortlandMenuItem<T> item) {
    final highlighted = index == _highlighted;
    final color = highlighted
        ? theme.onAccent
        : item.destructive
        ? theme.danger
        : theme.text;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: item.enabled,
        onTap: item.enabled ? () => _pick(index) : null,
        child: MouseRegion(
          onHover: (_) {
            final next = item.enabled ? index : -1;
            if (_highlighted != next) setState(() => _highlighted = next);
          },
          child: GestureDetector(
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
            onTap: () => _pick(index),
            child: Opacity(
              opacity: item.enabled ? 1 : 0.4,
              child: Container(
                constraints: BoxConstraints(minHeight: theme.metrics.controlHeight),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: highlighted ? theme.accent : null,
                  borderRadius: BorderRadius.circular(theme.metrics.controlRadius - 1),
                ),
                child: Row(
                  children: [
                    if (item.icon != null) ...[
                      IconTheme(
                        data: IconThemeData(color: color, size: theme.metrics.fontSize + 2),
                        child: item.icon!,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.body.copyWith(color: color),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
