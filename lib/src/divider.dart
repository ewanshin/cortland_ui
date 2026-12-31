import 'package:flutter/widgets.dart';

import 'theme.dart';

/// A thin line between parts of a page.
class CortlandDivider extends StatelessWidget {
  const CortlandDivider({super.key, this.axis = Axis.horizontal});

  /// The direction of the line.
  final Axis axis;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: axis == Axis.vertical ? 1 : null,
    height: axis == Axis.horizontal ? 1 : null,
    child: ColoredBox(color: CortlandTheme.of(context).separator),
  );
}
