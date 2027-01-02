import 'package:flutter/widgets.dart';

import 'badge.dart';
import 'pressable.dart';
import 'theme.dart';
import 'messages.dart';

/// A page of a [CortlandTabBar].
class CortlandTabItem {
  const CortlandTabItem({required this.icon, required this.label, this.selectedIcon, this.badge, this.key});

  final Widget icon;

  /// Shown instead of [icon] while the tab is selected. Defaults to [icon].
  final Widget? selectedIcon;
  final String label;

  /// A short count on the icon, usually a [Text] such as '3'. Hidden when null.
  final Widget? badge;

  /// Given to the tab's button, for tests.
  final Key? key;
}

/// The row of pages at the bottom of a phone screen.
///
/// Sits below the content and keeps clear of the home indicator.
class CortlandTabBar extends StatelessWidget {
  const CortlandTabBar({super.key, required this.items, required this.selected, required this.onSelected});

  final List<CortlandTabItem> items;
  final int selected;

  /// Called with the index of the tab that was tapped, also when it is the selected one.
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return CortlandMessagesClearance(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.menu,
          border: Border(top: BorderSide(color: theme.separator)),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: 6, bottom: bottom > 0 ? bottom : 6),
          child: Row(
            children: [
              for (final (index, item) in items.indexed)
                Expanded(
                  child: _Tab(item: item, selected: index == selected, onPressed: _tap(index)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  VoidCallback? _tap(int index) {
    final onSelected = this.onSelected;
    return onSelected == null ? null : () => onSelected(index);
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.item, required this.selected, required this.onPressed});

  final CortlandTabItem item;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final color = selected ? theme.accent : theme.secondaryText;
    final iconSize = theme.metrics.fontSize + 7;
    final icon = IconTheme(
      data: IconThemeData(color: color, size: iconSize),
      child: selected ? (item.selectedIcon ?? item.icon) : item.icon,
    );
    return MergeSemantics(
      key: item.key,
      child: Semantics(
        button: true,
        selected: selected,
        enabled: onPressed != null,
        onTap: onPressed,
        child: Pressable(
          onPressed: onPressed,
          builder: (context, state) => FocusRing(
            visible: state.focused,
            color: theme.accent,
            radius: theme.metrics.controlRadius,
            child: Opacity(
              opacity: state.pressed ? 0.6 : 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: iconSize + 2,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        icon,
                        if (item.badge != null)
                          PositionedDirectional(
                            top: -4,
                            start: iconSize * 0.55,
                            child: CortlandBadge(label: item.badge!),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.small.copyWith(color: color, fontSize: theme.metrics.smallFontSize - 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
