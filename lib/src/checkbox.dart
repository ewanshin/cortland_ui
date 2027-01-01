import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyphs.dart';
import 'pressable.dart';
import 'theme.dart';

/// A checkbox. Disabled when [onChanged] is null.
class CortlandCheckbox extends StatelessWidget {
  const CortlandCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.child,
    this.focusNode,
    this.semanticLabel,
  });

  /// Null shows the mixed state, for a "select all" box when only some items are selected.
  /// Pressing a mixed box reports true.
  final bool? value;
  final ValueChanged<bool>? onChanged;

  /// Shown after the box, and pressed together with it. Usually a [Text].
  final Widget? child;
  final FocusNode? focusNode;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final metrics = theme.metrics;
    final onChanged = this.onChanged;
    final toggle = onChanged == null ? null : () => onChanged(value != true);
    final size = metrics.fontSize + 3;
    final radius = metrics.controlRadius - 2;
    final filled = value != false;
    return MergeSemantics(
      child: Semantics(
        label: semanticLabel,
        checked: value ?? false,
        mixed: value == null,
        enabled: toggle != null,
        onTap: toggle,
        child: Pressable(
          onPressed: toggle,
          focusNode: focusNode,
          builder: (context, state) {
            final accent = state.pressed ? Color.lerp(theme.accent, const Color(0xFF000000), 0.18)! : theme.accent;
            return Opacity(
              opacity: toggle == null ? 0.4 : 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: metrics.controlHeight, minWidth: metrics.controlHeight),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: child == null ? MainAxisAlignment.center : MainAxisAlignment.start,
                  children: [
                    FocusRing(
                      visible: state.focused,
                      color: theme.accent,
                      radius: radius,
                      child: Container(
                        width: size,
                        height: size,
                        alignment: Alignment.center,
                        decoration: filled
                            ? BoxDecoration(color: accent, borderRadius: BorderRadius.circular(radius))
                            : controlDecoration(
                                theme,
                                pressed: state.pressed,
                              ).copyWith(borderRadius: BorderRadius.circular(radius)),
                        child: filled
                            ? GlyphIcon(
                                value == null ? Glyph.minus : Glyph.check,
                                color: theme.onAccent,
                                size: size * 0.68,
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
