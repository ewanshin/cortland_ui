import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'table.dart';
import 'theme.dart';

/// A title that shows and hides [child] below it. Starts closed.
class CortlandExpander extends StatefulWidget {
  const CortlandExpander({super.key, required this.title, required this.child});

  final Widget title;
  final Widget child;

  @override
  State<CortlandExpander> createState() => _CortlandExpanderState();
}

class _CortlandExpanderState extends State<CortlandExpander> {
  bool _open = false;

  void _toggle() => setState(() => _open = !_open);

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
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: theme.metrics.rowHeight),
                  child: Row(
                    children: [
                      CortlandDisclosure(open: _open),
                      const SizedBox(width: 6),
                      Expanded(
                        child: DefaultTextStyle(style: theme.body, child: widget.title),
                      ),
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
