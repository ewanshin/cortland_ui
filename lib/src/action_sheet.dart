import 'package:flutter/widgets.dart';

import 'bottom_sheet.dart';
import 'button.dart';
import 'pressable.dart';
import 'theme.dart';

/// One choice in [showCortlandActionSheet].
class CortlandSheetAction<T> {
  const CortlandSheetAction({
    required this.value,
    required this.label,
    this.icon,
    this.destructive = false,
    this.enabled = true,
    this.key,
  });

  final T value;
  final String label;
  final Widget? icon;

  /// Shows the label in the danger color, for deleting and the like.
  final bool destructive;
  final bool enabled;

  /// Given to the action's row, for tests.
  final Key? key;
}

/// Asks the user to pick one of a few actions from a panel at the bottom of the screen, as on a phone.
/// Completes with the picked value, or null when the user cancels.
///
/// For a menu at the pointer, such as on a desktop, use [showCortlandMenu].
Future<T?> showCortlandActionSheet<T>({
  required BuildContext context,
  Widget? title,
  Widget? message,
  required List<CortlandSheetAction<T>> actions,
  required String cancelLabel,
}) => showCortlandBottomSheet<T>(
  context: context,
  builder: (context) {
    final theme = CortlandTheme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null || message != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
              child: Column(
                children: [
                  if (title != null)
                    Semantics(
                      header: true,
                      child: DefaultTextStyle(style: theme.heading, textAlign: TextAlign.center, child: title),
                    ),
                  if (message != null) ...[
                    const SizedBox(height: 4),
                    DefaultTextStyle(style: theme.small, textAlign: TextAlign.center, child: message),
                  ],
                ],
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.content,
              borderRadius: BorderRadius.circular(theme.metrics.controlRadius + 4),
              border: Border.all(color: theme.separator),
            ),
            child: Column(
              children: [
                for (final (index, action) in actions.indexed) ...[
                  if (index > 0) Container(height: 1, color: theme.separator),
                  _ActionRow(action: action),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          CortlandButton(onPressed: () => Navigator.pop(context), child: Text(cancelLabel)),
        ],
      ),
    );
  },
);

class _ActionRow<T> extends StatelessWidget {
  const _ActionRow({required this.action});

  final CortlandSheetAction<T> action;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final color = action.destructive ? theme.danger : theme.accent;
    final onPressed = action.enabled ? () => Navigator.pop(context, action.value) : null;
    return Semantics(
      key: action.key,
      button: true,
      enabled: action.enabled,
      onTap: onPressed,
      child: Pressable(
        onPressed: onPressed,
        builder: (context, state) => Opacity(
          opacity: action.enabled ? 1 : 0.4,
          child: Container(
            constraints: BoxConstraints(minHeight: theme.metrics.rowHeight + 8),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            color: state.pressed
                ? theme.selection
                : state.hovered || state.focused
                ? theme.hover
                : null,
            child: Row(
              children: [
                if (action.icon != null) ...[
                  IconTheme(
                    data: IconThemeData(color: color, size: theme.metrics.fontSize + 3),
                    child: action.icon!,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(action.label, style: theme.body.copyWith(color: color)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
