import 'package:flutter/widgets.dart';

import 'glyphs.dart';
import 'pressable.dart';
import 'theme.dart';

/// A small rounded button for a filter or a choice in a row of them, such as 'This month' or a tag.
///
/// [selected] shows it filled with the accent. With [onDeleted] it carries a small clear mark that removes it.
/// Disabled when both [onPressed] and [onDeleted] are null.
class CortlandChip extends StatelessWidget {
  const CortlandChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.icon,
    this.onDeleted,
    this.deleteLabel,
  }) : assert(onDeleted == null || deleteLabel != null, 'A chip that can be removed needs a deleteLabel.');

  /// Usually a short [Text].
  final Widget label;
  final VoidCallback? onPressed;
  final bool selected;

  /// Shown before the label.
  final Widget? icon;
  final VoidCallback? onDeleted;

  /// Read by screen readers for the clear mark, such as 'Remove'.
  final String? deleteLabel;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final metrics = theme.metrics;
    final enabled = onPressed != null || onDeleted != null;
    final height = metrics.controlHeight - 2;
    final radius = height / 2;
    final color = selected ? theme.accent : theme.text;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Semantics(
        container: true,
        button: onPressed != null,
        selected: selected,
        enabled: enabled,
        onTap: onPressed,
        child: Pressable(
          onPressed: onPressed,
          builder: (context, state) => FocusRing(
            visible: state.focused,
            color: theme.accent,
            radius: radius,
            child: Container(
              constraints: BoxConstraints(minHeight: height),
              padding: EdgeInsetsDirectional.only(start: 10, end: onDeleted == null ? 10 : 4),
              decoration: BoxDecoration(
                color: selected
                    ? theme.accent.withValues(alpha: state.pressed ? 0.3 : 0.16)
                    : state.pressed
                    ? theme.selection
                    : state.hovered
                    ? theme.hover
                    : null,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: selected ? theme.accent.withValues(alpha: 0.55) : theme.controlBorder),
              ),
              child: IconTheme(
                data: IconThemeData(color: color, size: metrics.fontSize + 1),
                child: DefaultTextStyle(
                  style: theme.body.copyWith(color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[icon!, const SizedBox(width: 5)],
                      Flexible(child: label),
                      if (onDeleted != null) ...[const SizedBox(width: 2), _Delete(onDeleted!, deleteLabel!, color)],
                    ],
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

class _Delete extends StatelessWidget {
  const _Delete(this.onPressed, this.label, this.color);

  final VoidCallback onPressed;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final size = theme.metrics.fontSize + 3;
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: Pressable(
        onPressed: onPressed,
        builder: (context, state) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: state.hovered || state.pressed ? theme.hover : null),
          child: GlyphIcon(Glyph.clear, color: color.withValues(alpha: 0.7), size: size * 0.7),
        ),
      ),
    );
  }
}
