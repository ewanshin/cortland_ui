import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'theme.dart';

/// A rounded box that opens something when pressed, such as a budget or a report.
///
/// Looks like a [CortlandGroupBox] without a title. [selected] draws an accent border, for the item shown next to a
/// list. Not pressable when [onPressed] is null.
class CortlandCard extends StatelessWidget {
  const CortlandCard({
    super.key,
    this.onPressed,
    this.selected = false,
    this.padding = const EdgeInsets.all(12),
    required this.child,
  });

  final VoidCallback? onPressed;
  final bool selected;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final radius = theme.metrics.controlRadius + 4;
    Widget box(PressableState? state) => DecoratedBox(
      decoration: BoxDecoration(
        color: state == null
            ? theme.content
            : state.pressed
            ? Color.alphaBlend(theme.selection, theme.content)
            : state.hovered
            ? Color.alphaBlend(theme.hover, theme.content)
            : theme.content,
        borderRadius: BorderRadius.circular(radius),
        border: selected ? Border.all(color: theme.accent, width: 2) : Border.all(color: theme.separator),
      ),
      // A border only paints, so the thicker selected border doesn't move the content.
      child: Padding(
        padding: padding,
        child: DefaultTextStyle(style: theme.body, child: child),
      ),
    );
    if (onPressed == null) {
      return Semantics(container: true, selected: selected, child: box(null));
    }
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      onTap: onPressed,
      child: Pressable(
        onPressed: onPressed,
        builder: (context, state) =>
            FocusRing(visible: state.focused, color: theme.accent, radius: radius, child: box(state)),
      ),
    );
  }
}
