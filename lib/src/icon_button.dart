import 'package:flutter/widgets.dart';

import 'button.dart';
import 'tooltip.dart';

/// A plain button that shows only an icon, such as in a toolbar or at the end of a list row.
/// Disabled when [onPressed] is null.
class CortlandIconButton extends StatelessWidget {
  const CortlandIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.small = false,
    this.focusNode,
  });

  /// Usually an [Icon].
  final Widget icon;

  /// Shows when the pointer rests on the button. Also what screen readers call it.
  final String tooltip;
  final VoidCallback? onPressed;

  /// Defaults to the text color.
  final Color? color;
  final bool small;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: CortlandTooltip(
      message: tooltip,
      child: CortlandButton.plain(
        onPressed: onPressed,
        small: small,
        focusNode: focusNode,
        child: color == null
            ? icon
            : IconTheme.merge(
                data: IconThemeData(color: color),
                child: icon,
              ),
      ),
    ),
  );
}
