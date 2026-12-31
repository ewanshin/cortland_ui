import 'package:flutter/widgets.dart';

import 'theme.dart';

/// A thin line between parts of a page.
class CortlandDivider extends StatelessWidget {
  const CortlandDivider({super.key, this.space = 1, this.indent = 0, this.endIndent = 0, this.vertical = false});

  /// The room the line takes across it, with the line in the middle.
  final double space;
  final double indent;
  final double endIndent;

  /// Draws a line from top to bottom, such as between buttons in a row.
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final color = CortlandTheme.of(context).separator;
    final line = vertical
        ? Container(
            width: 1,
            margin: EdgeInsets.only(top: indent, bottom: endIndent),
            color: color,
          )
        : Container(
            height: 1,
            margin: EdgeInsetsDirectional.only(start: indent, end: endIndent),
            color: color,
          );
    return SizedBox(
      width: vertical ? space : null,
      height: vertical ? null : space,
      child: Center(child: line),
    );
  }
}
