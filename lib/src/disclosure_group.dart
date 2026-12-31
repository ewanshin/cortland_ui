import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'table.dart';
import 'theme.dart';

/// A title that shows or hides what is below it, such as advanced options or a folded group.
class CortlandDisclosureGroup extends StatefulWidget {
  const CortlandDisclosureGroup({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.initiallyExpanded = false,
    this.onExpansionChanged,
  });

  final Widget title;

  /// Shown at the end of the title row, such as a total. Stays visible while folded.
  final Widget? trailing;

  /// Shown below the title while open.
  final Widget child;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpansionChanged;

  @override
  State<CortlandDisclosureGroup> createState() => _CortlandDisclosureGroupState();
}

class _CortlandDisclosureGroupState extends State<CortlandDisclosureGroup> {
  late bool _open = widget.initiallyExpanded;

  void _toggle() {
    setState(() => _open = !_open);
    widget.onExpansionChanged?.call(_open);
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            expanded: _open,
            onTap: _toggle,
            child: Pressable(
              onPressed: _toggle,
              builder: (context, state) => FocusRing(
                visible: state.focused,
                color: theme.accent,
                radius: theme.metrics.controlRadius,
                child: Container(
                  constraints: BoxConstraints(minHeight: theme.metrics.rowHeight),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: state.pressed
                        ? theme.selection
                        : state.hovered
                        ? theme.hover
                        : null,
                    borderRadius: BorderRadius.circular(theme.metrics.controlRadius),
                  ),
                  child: Row(
                    children: [
                      CortlandDisclosure(open: _open),
                      const SizedBox(width: 6),
                      Expanded(
                        child: DefaultTextStyle(
                          style: theme.body,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          child: widget.title,
                        ),
                      ),
                      if (widget.trailing != null) ...[
                        const SizedBox(width: 8),
                        DefaultTextStyle(style: theme.small, child: widget.trailing!),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_open) widget.child,
      ],
    );
  }
}
