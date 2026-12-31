import 'package:flutter/widgets.dart';

import 'theme.dart';

/// A rounded box that groups related controls under an optional title, such as the fields of a form.
///
/// For a list of rows, such as on a settings page, use [CortlandListSection].
class CortlandGroupBox extends StatelessWidget {
  const CortlandGroupBox({super.key, this.title, this.padding = const EdgeInsets.all(12), required this.child});

  final Widget? title;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Semantics(
              header: true,
              child: DefaultTextStyle(style: theme.heading, child: title!),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.content,
            borderRadius: BorderRadius.circular(theme.metrics.controlRadius + 4),
            border: Border.all(color: theme.separator),
          ),
          child: Padding(
            padding: padding,
            child: DefaultTextStyle(style: theme.body, child: child),
          ),
        ),
      ],
    );
  }
}
