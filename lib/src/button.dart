import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'theme.dart';

enum _Kind { normal, primary, destructive, plain }

/// A push button. Disabled when [onPressed] is null.
class CortlandButton extends StatelessWidget {
  /// The standard button.
  const CortlandButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
    this.small = false,
    this.focusNode,
    this.autofocus = false,
  }) : _kind = _Kind.normal;

  /// An accent-colored button, for the one main action of a view.
  const CortlandButton.primary({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
    this.small = false,
    this.focusNode,
    this.autofocus = false,
  }) : _kind = _Kind.primary;

  /// For actions that are hard to undo, such as delete.
  const CortlandButton.destructive({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
    this.small = false,
    this.focusNode,
    this.autofocus = false,
  }) : _kind = _Kind.destructive;

  /// A button without a background, for toolbar icons.
  const CortlandButton.plain({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
    this.small = false,
    this.focusNode,
    this.autofocus = false,
  }) : _kind = _Kind.plain;

  final VoidCallback? onPressed;
  final Widget child;

  /// Shown before [child].
  final Widget? icon;

  /// A smaller button, for list rows and next to other controls.
  final bool small;
  final FocusNode? focusNode;
  final bool autofocus;
  final _Kind _kind;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final metrics = theme.metrics;
    final enabled = onPressed != null;
    final height = small ? metrics.smallControlHeight : metrics.controlHeight;
    final fontSize = small ? metrics.fontSize - 1 : metrics.fontSize;
    final padding = small ? metrics.controlPadding - 3 : metrics.controlPadding;
    final foreground = switch (_kind) {
      _Kind.normal || _Kind.plain => theme.text,
      _Kind.primary => theme.onAccent,
      _Kind.destructive => theme.danger,
    };
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        onTap: onPressed,
        child: Pressable(
          onPressed: onPressed,
          focusNode: focusNode,
          autofocus: autofocus,
          builder: (context, state) => Opacity(
            opacity: enabled ? 1 : 0.4,
            child: FocusRing(
              visible: state.focused,
              color: theme.accent,
              radius: metrics.controlRadius,
              child: DecoratedBox(
                decoration: _decoration(theme, state),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: height, minWidth: height),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: _kind == _Kind.plain ? padding / 2 : padding,
                      vertical: small ? 1 : 2,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: DefaultTextStyle(
                        style: theme.body.copyWith(color: foreground, fontSize: fontSize, fontWeight: FontWeight.w500),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        child: IconTheme(
                          data: IconThemeData(color: foreground, size: fontSize + 3),
                          child: icon == null
                              ? child
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    icon!,
                                    const SizedBox(width: 6),
                                    Flexible(child: child),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration _decoration(CortlandThemeData theme, PressableState state) {
    final radius = BorderRadius.circular(theme.metrics.controlRadius);
    switch (_kind) {
      case _Kind.plain:
        final color = state.pressed
            ? theme.selection
            : state.hovered
            ? theme.hover
            : null;
        return BoxDecoration(color: color, borderRadius: radius);
      case _Kind.primary:
        final color = state.pressed ? Color.lerp(theme.accent, const Color(0xFF000000), 0.18) : theme.accent;
        return BoxDecoration(color: color, borderRadius: radius);
      case _Kind.normal || _Kind.destructive:
        return controlDecoration(theme, pressed: state.pressed);
    }
  }
}

/// The background shared by buttons and combo boxes.
BoxDecoration controlDecoration(CortlandThemeData theme, {required bool pressed}) => BoxDecoration(
  color: pressed ? theme.controlPressed : theme.control,
  borderRadius: BorderRadius.circular(theme.metrics.controlRadius),
  border: Border.all(color: theme.controlBorder, width: 0.5),
  boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 1.5, offset: Offset(0, 0.5))],
);
