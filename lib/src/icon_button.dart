import 'package:flutter/widgets.dart';

import 'button.dart';
import 'tooltip.dart';

/// A plain button that shows only an icon, such as in a toolbar or at the end of a list row.
///
/// [tooltip] shows when the pointer rests on it and is read by screen readers. Disabled when [onPressed] is null.
class CortlandIconButton extends StatelessWidget {
  const CortlandIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.small = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Defaults to the text color.
  final Color? color;
  final bool small;

  @override
  Widget build(BuildContext context) => CortlandTooltip(
    message: tooltip,
    child: CortlandButton.plain(
      onPressed: onPressed,
      small: small,
      child: Icon(icon, semanticLabel: tooltip, color: color),
    ),
  );
}
