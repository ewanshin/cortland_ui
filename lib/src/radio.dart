import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'theme.dart';

/// One choice of several, of which exactly one is picked. Disabled when [onChanged] is null.
///
/// For a few short choices side by side, [CortlandSegmentedControl] often fits better.
class CortlandRadio<T> extends StatelessWidget {
  const CortlandRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.child,
    this.focusNode,
    this.semanticLabel,
  });

  /// The value this choice stands for.
  final T value;

  /// The value that is picked now. This choice shows as picked when it equals [value].
  final T? groupValue;

  /// Called with [value] when this choice is pressed and was not picked.
  final ValueChanged<T>? onChanged;

  /// Shown after the circle, and pressed together with it. Usually a [Text].
  final Widget? child;
  final FocusNode? focusNode;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final metrics = theme.metrics;
    final selected = value == groupValue;
    final onChanged = this.onChanged;
    final pick = onChanged == null
        ? null
        : () {
            if (!selected) onChanged(value);
          };
    final size = metrics.fontSize + 3;
    return MergeSemantics(
      child: Semantics(
        label: semanticLabel,
        checked: selected,
        inMutuallyExclusiveGroup: true,
        enabled: pick != null,
        onTap: pick,
        child: Pressable(
          onPressed: pick,
          focusNode: focusNode,
          builder: (context, state) {
            final accent = state.pressed ? Color.lerp(theme.accent, const Color(0xFF000000), 0.18)! : theme.accent;
            return Opacity(
              opacity: pick == null ? 0.4 : 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: metrics.controlHeight, minWidth: metrics.controlHeight),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FocusRing(
                      visible: state.focused,
                      color: theme.accent,
                      radius: size / 2,
                      child: Container(
                        width: size,
                        height: size,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected ? accent : (state.pressed ? theme.controlPressed : theme.control),
                          border: selected ? null : Border.all(color: theme.controlBorder),
                        ),
                        child: selected
                            ? Container(
                                width: size * 0.38,
                                height: size * 0.38,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: theme.onAccent),
                              )
                            : null,
                      ),
                    ),
                    if (child != null) ...[
                      const SizedBox(width: 7),
                      Flexible(
                        child: DefaultTextStyle(style: theme.body, child: child!),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
