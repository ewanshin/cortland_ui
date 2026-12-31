import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:flutter/widgets.dart';

import 'theme.dart';

/// A spinning mark for work of unknown length, such as loading a page.
///
/// For work whose progress is known, use [CortlandProgressBar]. It never stops moving, so tests that show it
/// can't use `pumpAndSettle`.
class CortlandActivityIndicator extends StatelessWidget {
  const CortlandActivityIndicator({super.key, this.size, this.semanticLabel});

  /// Defaults to a size that matches the text.
  final double? size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final side = size ?? theme.metrics.fontSize + 5;
    return Semantics(
      label: semanticLabel,
      child: SizedBox.square(
        dimension: side,
        child: CupertinoActivityIndicator(radius: side / 2, color: theme.secondaryText),
      ),
    );
  }
}
