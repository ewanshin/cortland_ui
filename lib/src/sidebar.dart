import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'surface.dart';
import 'theme.dart';

/// The navigation area at the left of a window, made of [CortlandSidebarHeader]s and [CortlandSidebarItem]s.
class CortlandSidebar extends StatelessWidget {
  const CortlandSidebar({super.key, this.width = 210, this.top, required this.children, this.bottom = const []});

  final double width;

  /// Stays at the top while [children] scroll. Usually a search field.
  final Widget? top;
  final List<Widget> children;

  /// Stay at the bottom while [children] scroll. Usually the pages for connections and settings.
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return Container(
      width: width,
      foregroundDecoration: BoxDecoration(
        border: Border(right: BorderSide(color: theme.separator)),
      ),
      child: CortlandSurface(
        color: theme.sidebar,
        child: SafeArea(
          right: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (top != null) Padding(padding: const EdgeInsets.fromLTRB(10, 10, 10, 2), child: top),
              Expanded(
                child: ListView(padding: const EdgeInsets.all(10), children: children),
              ),
              if (bottom.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: bottom),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class CortlandSidebarHeader extends StatelessWidget {
  const CortlandSidebarHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
      child: Text(text, style: CortlandTheme.of(context).small.copyWith(fontWeight: FontWeight.w600)),
    ),
  );
}

class CortlandSidebarItem extends StatelessWidget {
  const CortlandSidebarItem({
    super.key,
    this.icon,
    required this.label,
    this.trailing,
    required this.selected,
    required this.onTap,
  });

  final Widget? icon;
  final String label;
  final Widget? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      onTap: onTap,
      child: Pressable(
        onPressed: onTap,
        builder: (context, state) => FocusRing(
          visible: state.focused,
          color: theme.accent,
          radius: theme.metrics.controlRadius,
          child: Container(
            constraints: BoxConstraints(minHeight: theme.metrics.rowHeight),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: selected || state.pressed
                  ? theme.selection
                  : state.hovered
                  ? theme.hover
                  : null,
              borderRadius: BorderRadius.circular(theme.metrics.controlRadius),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  IconTheme(
                    data: IconThemeData(color: theme.accent, size: theme.metrics.fontSize + 4),
                    child: icon!,
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: selected ? theme.body.copyWith(fontWeight: FontWeight.w600) : theme.body,
                  ),
                ),
                if (trailing != null) DefaultTextStyle(style: theme.small, child: trailing!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
