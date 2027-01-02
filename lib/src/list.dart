import 'package:flutter/widgets.dart';

import 'checkbox.dart';
import 'pressable.dart';
import 'switch.dart';
import 'theme.dart';

/// A row of a list. Filled with the accent color when [selected].
class CortlandListTile extends StatelessWidget {
  const CortlandListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.selected = false,
    this.onTap,
    this.onLongPress,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;

  /// Pressing and holding, such as to start selecting several rows.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final foreground = selected ? theme.onAccent : theme.text;
    final secondary = selected ? theme.onAccent.withValues(alpha: 0.85) : theme.secondaryText;
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: theme.metrics.rowHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: IconTheme(
          data: IconThemeData(color: foreground, size: theme.metrics.fontSize + 5),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 10)],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DefaultTextStyle(
                      style: theme.body.copyWith(color: foreground),
                      child: title,
                    ),
                    if (subtitle != null)
                      DefaultTextStyle(
                        style: theme.small.copyWith(color: secondary),
                        child: subtitle!,
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 12),
                DefaultTextStyle(
                  style: theme.body.copyWith(color: secondary),
                  child: trailing!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (onTap == null && onLongPress == null) return row;
    return Semantics(
      button: true,
      selected: selected,
      onTap: onTap,
      onLongPress: onLongPress,
      child: GestureDetector(excludeFromSemantics: true, onLongPress: onLongPress, child: _pressable(theme, row)),
    );
  }

  Widget _pressable(CortlandThemeData theme, Widget row) => Pressable(
    onPressed: onTap,
    builder: (context, state) => FocusRing(
      visible: state.focused,
      color: theme.accent,
      radius: theme.metrics.controlRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? theme.accent
              : state.pressed
              ? theme.selection
              : state.hovered
              ? theme.hover
              : null,
          borderRadius: BorderRadius.circular(theme.metrics.controlRadius),
        ),
        child: row,
      ),
    ),
  );
}

/// Groups rows in a rounded box with separators, as on a settings page.
///
/// For a list of selectable rows, use [CortlandListTile]s without this box.
class CortlandListSection extends StatelessWidget {
  const CortlandListSection({super.key, this.header, this.footer, required this.children});

  final Widget? header;
  final Widget? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: DefaultTextStyle(style: theme.heading, child: header!),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.content,
            borderRadius: BorderRadius.circular(theme.metrics.controlRadius + 4),
            border: Border.all(color: theme.separator),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(height: 1, child: ColoredBox(color: theme.separator)),
                  ),
                child,
              ],
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            child: DefaultTextStyle(style: theme.small, child: footer!),
          ),
      ],
    );
  }
}

/// A row with a switch, for settings. A press anywhere on the row toggles it. Disabled when [onChanged] is null.
class CortlandSwitchTile extends StatelessWidget {
  const CortlandSwitchTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Widget title;
  final Widget? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: CortlandListTile(
        title: title,
        subtitle: subtitle,
        trailing: CortlandSwitch(value: value, onChanged: onChanged),
      ),
    ),
  );
}

/// A row with a checkbox before its title. A tap anywhere on the row toggles it; [trailing], such as a button
/// that opens the row's children, keeps its own taps. Sized like [CortlandSwitchTile].
class CortlandCheckboxTile extends StatelessWidget {
  const CortlandCheckboxTile({
    super.key,
    this.checkboxKey,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.indent = 0,
    this.trailing,
  });

  /// Given to the inner [CortlandCheckbox], so that tests can read its value.
  final Key? checkboxKey;

  /// Null shows the mixed state; a tap then reports true.
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final Widget title;
  final Widget? subtitle;

  /// Room before the checkbox, for rows nested under another row.
  final double indent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final onChanged = this.onChanged;
    Widget row = MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onChanged == null ? null : () => onChanged(value != true),
        child: CortlandListTile(
          // The whole row takes the taps, so the box needs no touch-sized room of its own: kept within the
          // row's height, the row is as tall as a switch row.
          leading: SizedBox(
            height: theme.metrics.rowHeight - 12,
            child: CortlandCheckbox(key: checkboxKey, value: value, onChanged: onChanged),
          ),
          title: title,
          subtitle: subtitle,
        ),
      ),
    );
    if (trailing case final trailing?) {
      row = Row(
        children: [
          Expanded(child: row),
          trailing,
          const SizedBox(width: 8),
        ],
      );
    }
    if (indent == 0) return row;
    return Padding(
      padding: EdgeInsetsDirectional.only(start: indent),
      child: row,
    );
  }
}
