import 'package:flutter/widgets.dart';

import 'contrast.dart';
import 'glyphs.dart';
import 'pressable.dart';
import 'theme.dart';

const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF000000);

/// White or black, whichever reads better on [fill].
Color _inkOn(Color fill) => contrastRatio(_white, fill) >= contrastRatio(_black, fill) ? _white : _black;

/// A row of color swatches to pick one of [colors] by its index, with an optional first swatch for no color
/// of its own, shown when [noneLabel] is given and reported as null.
///
/// Each swatch carries the key `<keyPrefix>_<index>`, and the none swatch `<keyPrefix>_none`, so that tests
/// can find them. A null [onChanged] disables the picker.
class CortlandColorPicker extends StatelessWidget {
  const CortlandColorPicker({
    super.key,
    required this.colors,
    required this.selected,
    required this.onChanged,
    this.keyPrefix = 'color',
    this.noneLabel,
  });

  final List<Color> colors;

  /// The index into [colors], or null for none.
  final int? selected;
  final ValueChanged<int?>? onChanged;
  final String keyPrefix;

  /// The short text on the none swatch, such as "Auto". Without it there is no none swatch.
  final String? noneLabel;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final onChanged = this.onChanged;
    Widget swatch({
      required Key key,
      required Color color,
      required bool isSelected,
      required int? pick,
      Widget? child,
    }) {
      return Semantics(
        key: key,
        container: true,
        button: true,
        selected: isSelected,
        enabled: onChanged != null,
        onTap: onChanged == null ? null : () => onChanged(pick),
        child: Pressable(
          onPressed: onChanged == null ? null : () => onChanged(pick),
          builder: (context, state) => FocusRing(
            visible: state.focused,
            color: theme.accent,
            radius: 16,
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? theme.text : const Color(0x00000000), width: 2),
              ),
              child: isSelected && child == null ? GlyphIcon(Glyph.check, color: _inkOn(color), size: 14) : child,
            ),
          ),
        ),
      );
    }

    return Opacity(
      opacity: onChanged == null ? 0.4 : 1,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (noneLabel != null)
            swatch(
              key: Key('${keyPrefix}_none'),
              color: theme.controlPressed,
              isSelected: selected == null,
              pick: null,
              child: Text(noneLabel!, style: theme.small.copyWith(fontSize: 10)),
            ),
          for (final (i, c) in colors.indexed)
            swatch(key: Key('${keyPrefix}_$i'), color: c, isSelected: selected == i, pick: i),
        ],
      ),
    );
  }
}
