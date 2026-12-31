import 'package:flutter/widgets.dart';

typedef PressableState = ({bool hovered, bool pressed, bool focused});

/// The press behavior shared by the widgets: hover, press, focus, Enter and Space.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.onPressed, required this.builder, this.focusNode, this.autofocus = false});

  /// Disabled when null.
  final VoidCallback? onPressed;
  final Widget Function(BuildContext context, PressableState state) builder;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  late final Map<Type, Action<Intent>> _actions = {
    ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed?.call()),
    ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(onInvoke: (_) => widget.onPressed?.call()),
  };

  @override
  void didUpdateWidget(Pressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) _pressed = false;
  }

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    enabled: _enabled,
    focusNode: widget.focusNode,
    autofocus: widget.autofocus,
    actions: _actions,
    onShowHoverHighlight: (value) => setState(() => _hovered = value),
    onShowFocusHighlight: (value) => setState(() => _focused = value),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.onPressed,
      child: widget.builder(context, (
        hovered: _enabled && _hovered,
        pressed: _enabled && _pressed,
        focused: _enabled && _focused,
      )),
    ),
  );
}

/// The accent-colored ring around a focused widget. Takes no layout space.
class FocusRing extends StatelessWidget {
  const FocusRing({super.key, required this.visible, required this.color, required this.radius, required this.child});

  final bool visible;
  final Color color;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: visible ? _RingPainter(color.withValues(alpha: 0.55), radius) : null,
    child: child,
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.color, this.radius);

  static const _width = 3.0;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).inflate(_width / 2),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width
      ..color = color,
  );

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => color != oldDelegate.color || radius != oldDelegate.radius;
}
