import 'package:flutter/widgets.dart';

import 'button.dart';
import 'icon_button.dart';
import 'menu.dart';

/// A button that opens a menu below itself, for a page's less common actions.
///
/// Give it an [icon] with a [tooltip], or any other [child].
class CortlandMenuButton<T> extends StatelessWidget {
  const CortlandMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
    this.icon,
    this.tooltip,
    this.child,
    this.semanticLabel,
    this.small = false,
  }) : assert((icon == null) != (child == null), 'Give either an icon or a child.'),
       assert((icon == null) == (tooltip == null), 'An icon needs a tooltip, and a child takes none.');

  final List<CortlandMenuEntry<T>> items;

  /// Called with the picked item's value. Disabled when null.
  final ValueChanged<T>? onSelected;

  /// Usually an [Icon], such as three dots.
  final Widget? icon;

  /// Shows when the pointer rests on the [icon]. Also what screen readers call the button.
  final String? tooltip;
  final Widget? child;

  /// Read by screen readers when [child] has no text.
  final String? semanticLabel;
  final bool small;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final position = box.localToGlobal(Offset(0, box.size.height + 2));
    final picked = await showCortlandMenu<T>(context: context, position: position, items: items);
    if (picked != null) onSelected?.call(picked);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: Builder(
      builder: (context) {
        final onPressed = onSelected == null ? null : () => _open(context);
        return icon == null
            ? CortlandButton.plain(onPressed: onPressed, small: small, child: child!)
            : CortlandIconButton(icon: icon!, tooltip: tooltip!, small: small, onPressed: onPressed);
      },
    ),
  );
}

/// Opens a menu where the user clicks with the right button, or presses and holds on a touch screen.
class CortlandContextMenu<T> extends StatelessWidget {
  const CortlandContextMenu({super.key, required this.items, required this.onSelected, required this.child});

  /// Built when the menu opens, so that it can depend on the current state.
  final List<CortlandMenuEntry<T>> Function() items;

  /// Called with the picked item's value. Disabled when null.
  final ValueChanged<T>? onSelected;
  final Widget child;

  Future<void> _open(BuildContext context, Offset position) async {
    final picked = await showCortlandMenu<T>(context: context, position: position, items: items());
    if (picked != null) onSelected?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    if (onSelected == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.deferToChild,
      onSecondaryTapUp: (details) => _open(context, details.globalPosition),
      onLongPressStart: (details) => _open(context, details.globalPosition),
      child: child,
    );
  }
}
