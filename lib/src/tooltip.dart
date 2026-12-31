import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Shows [message] after the pointer rests on [child], or on a long press with touch.
class CortlandTooltip extends StatelessWidget {
  const CortlandTooltip({super.key, required this.message, required this.child});

  /// No tooltip is shown when empty.
  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (message.isEmpty) return child;
    final theme = CortlandTheme.of(context);
    return RawTooltip(
      semanticsTooltip: message,
      hoverDelay: const Duration(milliseconds: 700),
      ignorePointer: true,
      positionDelegate: (position) => positionDependentBox(
        size: position.overlaySize,
        childSize: position.tooltipSize,
        target: position.target,
        verticalOffset: position.targetSize.height / 2 + 6,
        preferBelow: true,
      ),
      tooltipBuilder: (context, animation) => FadeTransition(
        opacity: animation,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.menu,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: theme.controlBorder, width: 0.5),
            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2))],
          ),
          child: Text(message, style: theme.small.copyWith(color: theme.text)),
        ),
      ),
      child: child,
    );
  }
}
