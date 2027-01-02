import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyphs.dart';
import 'theme.dart';

/// Goes back one page. The app gives the [label], such as the name of the page before.
class CortlandBackButton extends StatelessWidget {
  const CortlandBackButton({super.key, required this.onPressed, required this.semanticLabel, this.label});

  final VoidCallback? onPressed;

  /// Read by screen readers, such as 'Back'.
  final String semanticLabel;

  /// Shown next to the arrow. Leave it null to show the arrow alone.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final size = theme.metrics.fontSize + 3;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      button: true,
      onTap: onPressed,
      child: CortlandButton.plain(
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlyphIcon(Glyph.back, color: theme.accent, size: size),
            if (label != null) ...[
              const SizedBox(width: 2),
              Text(label!, style: theme.body.copyWith(color: theme.accent)),
            ],
          ],
        ),
      ),
    );
  }
}
