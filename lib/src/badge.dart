import 'package:flutter/widgets.dart';

import 'theme.dart';

/// A small red count, such as unread or overdue items.
class CortlandBadge extends StatelessWidget {
  const CortlandBadge({super.key, required this.label, this.color});

  /// Usually a short [Text], such as '3'.
  final Widget label;

  /// Defaults to [CortlandThemeData.danger].
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final size = theme.metrics.smallFontSize;
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: size + 7, minHeight: size + 7),
      child: DecoratedBox(
        decoration: BoxDecoration(color: color ?? theme.danger, borderRadius: BorderRadius.circular(size)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          // Centred in the minimum size, and no wider than the label when there is more room.
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: DefaultTextStyle(
              maxLines: 1,
              style: theme.small.copyWith(
                color: const Color(0xFFFFFFFF),
                fontSize: size,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
              child: label,
            ),
          ),
        ),
      ),
    );
  }
}
