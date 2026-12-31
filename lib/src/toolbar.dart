import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyphs.dart';
import 'theme.dart';

/// The bar at the top of a page: an optional back button, a title and buttons for the page.
class CortlandToolbar extends StatelessWidget {
  const CortlandToolbar({super.key, this.leading, this.title, this.subtitle, this.actions = const [], this.bottom});

  /// Usually a [CortlandBackButton].
  final Widget? leading;
  final Widget? title;
  final Widget? subtitle;

  /// Usually plain buttons with icons, the main one last.
  final List<Widget> actions;

  /// A second row below the title, such as a search field or filters.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.window,
        border: Border(bottom: BorderSide(color: theme.separator)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: theme.metrics.controlHeight + 4),
                child: Row(
                  children: [
                    if (leading != null) leading! else const SizedBox(width: 8),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (title != null)
                            Semantics(
                              header: true,
                              child: DefaultTextStyle(
                                style: theme.heading.copyWith(fontSize: theme.metrics.fontSize + 2),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                child: title!,
                              ),
                            ),
                          if (subtitle != null)
                            DefaultTextStyle(
                              style: theme.small,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              child: subtitle!,
                            ),
                        ],
                      ),
                    ),
                    for (final action in actions) ...[const SizedBox(width: 4), action],
                  ],
                ),
              ),
              if (bottom != null) Padding(padding: const EdgeInsets.fromLTRB(8, 6, 8, 2), child: bottom),
            ],
          ),
        ),
      ),
    );
  }
}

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
