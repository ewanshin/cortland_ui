import 'package:flutter/widgets.dart';

import 'theme.dart';

/// A label above any control, and a helper or error text below it, drawn like [CortlandTextField]'s own.
///
/// For controls without a label of their own, such as a combo box, a date field or a row of buttons.
class CortlandLabeled extends StatelessWidget {
  const CortlandLabeled({super.key, this.label, this.helperText, this.errorText, required this.child});

  final String? label;

  /// Shown below [child], unless there is an [errorText].
  final String? helperText;

  /// Shown below [child] in the danger color, and announced when it appears.
  final String? errorText;
  final Widget child;

  @override
  Widget build(BuildContext context) => labeledColumn(
    context,
    label: label,
    helperText: helperText,
    errorText: errorText,
    crossAxisAlignment: CrossAxisAlignment.start,
    child: child,
  );
}

/// The label, helper and error layout shared by [CortlandLabeled] and [CortlandTextField]. Not exported.
///
/// [wrapLabel] lets the text field keep its label out of semantics (the field reads it) and focus on a tap.
Widget labeledColumn(
  BuildContext context, {
  required String? label,
  required String? helperText,
  required String? errorText,
  required CrossAxisAlignment crossAxisAlignment,
  Widget Function(Widget label)? wrapLabel,
  required Widget child,
}) {
  final below = errorText ?? helperText;
  if (label == null && below == null) return child;
  final theme = CortlandTheme.of(context);
  Widget? title;
  if (label != null) {
    title = Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 4),
      child: Text(label, style: theme.small.copyWith(fontWeight: FontWeight.w500)),
    );
    if (wrapLabel != null) title = wrapLabel(title);
  }
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: crossAxisAlignment,
    children: [
      ?title,
      child,
      if (below != null)
        Padding(
          padding: const EdgeInsets.only(left: 2, top: 4),
          child: Semantics(
            liveRegion: errorText != null,
            child: Text(below, style: errorText != null ? theme.small.copyWith(color: theme.danger) : theme.small),
          ),
        ),
    ],
  );
}
