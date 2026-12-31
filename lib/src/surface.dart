import 'package:flutter/widgets.dart';

import 'theme.dart';

/// The window background. Gives the text and icons below it their default style.
class CortlandSurface extends StatelessWidget {
  const CortlandSurface({super.key, this.color, required this.child});

  /// Defaults to [CortlandThemeData.window].
  final Color? color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return ColoredBox(
      color: color ?? theme.window,
      child: DefaultTextStyle(
        style: theme.body,
        child: IconTheme(
          data: IconThemeData(color: theme.text, size: theme.metrics.fontSize + 3),
          child: child,
        ),
      ),
    );
  }
}
