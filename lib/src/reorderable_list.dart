import 'package:flutter/widgets.dart';

import 'glyphs.dart';
import 'theme.dart';

/// A list whose rows the user can put in a new order by dragging them by a [CortlandDragHandle].
///
/// Every child needs a key that stays with its row.
class CortlandReorderableList extends StatelessWidget {
  const CortlandReorderableList({
    super.key,
    required this.children,
    required this.onReorderItem,
    this.padding,
    this.shrinkWrap = false,
    this.physics,
  });

  final List<Widget> children;

  /// Called with the row's old index and its new one, counted in the list without that row.
  final void Function(int oldIndex, int newIndex) onReorderItem;
  final EdgeInsetsGeometry? padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return ReorderableList(
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: physics,
      itemCount: children.length,
      onReorderItem: onReorderItem,
      itemBuilder: (context, index) => children[index],
      proxyDecorator: (child, index, animation) => DecoratedBox(
        decoration: BoxDecoration(
          color: theme.content,
          borderRadius: BorderRadius.circular(theme.metrics.controlRadius),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 3))],
        ),
        child: child,
      ),
    );
  }
}

/// The grip that drags its row of a [CortlandReorderableList]. Dragging starts at once, so that a press and hold
/// elsewhere on the row stays free for other uses, such as selecting.
class CortlandDragHandle extends StatelessWidget {
  const CortlandDragHandle({super.key, required this.index, required this.semanticLabel});

  /// The row's index in the list.
  final int index;

  /// Read by screen readers, such as 'Drag to reorder'.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final size = theme.metrics.fontSize + 3;
    return Semantics(
      label: semanticLabel,
      child: ReorderableDragStartListener(
        index: index,
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: GlyphIcon(Glyph.handle, color: theme.secondaryText, size: size),
          ),
        ),
      ),
    );
  }
}
