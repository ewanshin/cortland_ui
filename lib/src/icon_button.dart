import 'package:flutter/widgets.dart';

import 'button.dart';
import 'tooltip.dart';

/// A button with only an icon. Disabled when [onPressed] is null.
class CortlandIconButton extends StatelessWidget {
  const CortlandIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.small = false,
    this.focusNode,
  });

  final Widget icon;

  /// Also what screen readers call the button.
  final String tooltip;
  final VoidCallback? onPressed;
  final bool small;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: CortlandTooltip(
      message: tooltip,
      child: CortlandButton.plain(onPressed: onPressed, small: small, focusNode: focusNode, child: icon),
    ),
  );
}
