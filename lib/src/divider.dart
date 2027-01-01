import 'package:flutter/widgets.dart';

import 'theme.dart';

/// A thin line between parts of a page.
class CortlandDivider extends StatelessWidget {
  const CortlandDivider({super.key, this.axis = Axis.horizontal, this.space = 1, this.indent = 0, this.endIndent = 0});

  /// The direction of the line. A vertical one fits between buttons in a row.
  final Axis axis;

  /// The room the line takes across it, with the line in the middle.
  final double space;
  final double indent;
  final double endIndent;

  @override
  Widget build(BuildContext context) {
    final color = CortlandTheme.of(context).separator;
    final vertical = axis == Axis.vertical;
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
