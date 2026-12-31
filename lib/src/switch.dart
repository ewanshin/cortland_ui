import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'theme.dart';

/// An on/off switch. Disabled when [onChanged] is null.
class CortlandSwitch extends StatelessWidget {
  const CortlandSwitch({super.key, required this.value, required this.onChanged, this.focusNode, this.semanticLabel});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final FocusNode? focusNode;
  final String? semanticLabel;

  static const _duration = Duration(milliseconds: 160);

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final size = theme.metrics.switchSize;
    final onChanged = this.onChanged;
    final toggle = onChanged == null ? null : () => onChanged(!value);
    return MergeSemantics(
      child: Semantics(
        label: semanticLabel,
        toggled: value,
        enabled: toggle != null,
        onTap: toggle,
        child: Pressable(
          onPressed: toggle,
          focusNode: focusNode,
          builder: (context, state) => Opacity(
            opacity: toggle == null ? 0.4 : 1,
            child: FocusRing(
              visible: state.focused,
              color: theme.accent,
              radius: size.height / 2,
              child: AnimatedContainer(
                duration: _duration,
                width: size.width,
                height: size.height,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: value ? theme.accent : theme.switchOff,
                  borderRadius: BorderRadius.circular(size.height / 2),
                ),
                child: AnimatedAlign(
                  duration: _duration,
                  curve: Curves.easeOut,
                  alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: _duration,
                    width: size.height - 4 + (state.pressed ? 3 : 0),
                    height: size.height - 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFFFF),
                      borderRadius: BorderRadius.circular(size.height / 2),
                      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 2, offset: Offset(0, 1))],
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
}
