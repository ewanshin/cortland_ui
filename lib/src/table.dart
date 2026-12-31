import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'glyphs.dart';
import 'theme.dart';

/// A column of a [CortlandTable].
@immutable
class CortlandTableColumn {
  const CortlandTableColumn({
    required this.label,
    required this.width,
    this.expands = false,
    this.alignment = AlignmentDirectional.centerStart,
  });

  final String label;

  /// The width, or the least width when it [expands].
  final double width;

  /// Takes the room that the other columns leave.
  final bool expands;
  final AlignmentGeometry alignment;
}

/// A table of many rows, of which only the visible ones are built. Its rows can form a tree.
///
/// The arrow keys, Page Up, Page Down, Home and End move the selection. In a tree, right and left open and close a
/// row. The table scrolls sideways where the columns don't fit.
class CortlandTable extends StatefulWidget {
  const CortlandTable({
    super.key,
    required this.columns,
    required this.rowCount,
    required this.cellBuilder,
    required this.rowLabel,
    this.selected,
    this.onSelected,
    this.onPressed,
    this.isOpen,
    this.depthOf,
    this.onToggle,
    this.onMenu,
    this.rowColor,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  });

  final List<CortlandTableColumn> columns;
  final int rowCount;
  final Widget Function(BuildContext context, int row, int column) cellBuilder;

  /// What a screen reader says for a row.
  final String Function(int row) rowLabel;
  final int? selected;

  /// Called when a click or a key moves the selection.
  final ValueChanged<int>? onSelected;

  /// Called for a click on a row, and for Enter and Space on the selected one.
  final ValueChanged<int>? onPressed;

  /// Whether a row of a tree is open. Null for a row that has none below it.
  final bool? Function(int row)? isOpen;

  /// How deep a row of a tree is. With it, the left arrow key goes from a closed row to the one that it is in.
  final int Function(int row)? depthOf;

  /// Called when the right or left arrow key opens or closes a row.
  final ValueChanged<int>? onToggle;

  /// Called for a click with the right button, a long press, or the menu key, with a place in the window.
  final void Function(int row, Offset position)? onMenu;
  final Color? Function(int row)? rowColor;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  State<CortlandTable> createState() => _CortlandTableState();
}

class _CortlandTableState extends State<CortlandTable> {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();
  FocusNode? _own;
  bool _focused = false;
  int? _hovered;

  static const _padding = 12.0;
  static const _gap = 10.0;

  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode(debugLabel: 'CortlandTable'));
  double get _rowHeight => CortlandTheme.of(context).metrics.rowHeight;

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    _own?.dispose();
    super.dispose();
  }

  void _select(int row) {
    if (widget.rowCount == 0 || widget.onSelected == null) return;
    row = row.clamp(0, widget.rowCount - 1);
    widget.onSelected!(row);
    final position = _vertical.position;
    final top = row * _rowHeight, bottom = top + _rowHeight;
    if (top < position.pixels) {
      position.jumpTo(top);
    } else if (bottom > position.pixels + position.viewportDimension) {
      position.jumpTo(bottom - position.viewportDimension);
    }
  }

  /// The row that this one is in.
  void _toParent(int row) {
    final depths = widget.depthOf;
    if (depths == null) return;
    for (var i = row - 1; i >= 0; i--) {
      if (depths(i) < depths(row)) return _select(i);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || widget.rowCount == 0) return KeyEventResult.ignored;
    final row = widget.selected;
    final page = math.max(1, _vertical.position.viewportDimension ~/ _rowHeight - 1);
    final isOpen = row == null ? null : widget.isOpen?.call(row);
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _select(row == null ? 0 : row + 1);
      case LogicalKeyboardKey.arrowUp:
        _select(row == null ? widget.rowCount - 1 : row - 1);
      case LogicalKeyboardKey.pageDown:
        _select((row ?? 0) + page);
      case LogicalKeyboardKey.pageUp:
        _select((row ?? 0) - page);
      case LogicalKeyboardKey.home:
        _select(0);
      case LogicalKeyboardKey.end:
        _select(widget.rowCount - 1);
      case LogicalKeyboardKey.arrowRight when isOpen == false:
        widget.onToggle?.call(row!);
      case LogicalKeyboardKey.arrowLeft when isOpen == true:
        widget.onToggle?.call(row!);
      case LogicalKeyboardKey.arrowLeft when row != null && widget.depthOf != null:
        _toParent(row);
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter || LogicalKeyboardKey.space when row != null:
        if (event is KeyDownEvent) widget.onPressed?.call(row);
      case LogicalKeyboardKey.contextMenu when row != null:
        _menuAtRow(row);
      case LogicalKeyboardKey.f10 when row != null && HardwareKeyboard.instance.isShiftPressed:
        _menuAtRow(row);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _menuAtRow(int row) {
    final box = context.findRenderObject()! as RenderBox;
    final y = _headerHeight + (row + 1) * _rowHeight - _vertical.offset;
    widget.onMenu?.call(row, box.localToGlobal(Offset(_padding * 2, y.clamp(_headerHeight, box.size.height))));
  }

  double get _headerHeight => CortlandTheme.of(context).metrics.controlHeight;

  Widget _cells(List<double> widths, Widget Function(int column) cell) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: _padding),
    child: Row(
      children: [
        for (final (i, column) in widget.columns.indexed) ...[
          if (i > 0) const SizedBox(width: _gap),
          SizedBox(
            width: widths[i],
            child: Align(alignment: column.alignment, child: cell(i)),
          ),
        ],
      ],
    ),
  );

  Widget _row(CortlandThemeData theme, List<double> widths, int row) {
    final selected = row == widget.selected;
    final color = selected
        ? theme.accent.withValues(alpha: _focused ? 0.28 : 0.18)
        : row == _hovered
        ? theme.hover
        : null;
    final tint = widget.rowColor?.call(row);
    void press() {
      _focus.requestFocus();
      widget.onSelected?.call(row);
      widget.onPressed?.call(row);
    }

    void menu(Offset position) {
      _focus.requestFocus();
      widget.onSelected?.call(row);
      widget.onMenu?.call(row, position);
    }

    return Semantics(
      container: true,
      label: widget.rowLabel(row),
      selected: selected,
      expanded: widget.isOpen?.call(row),
      onTap: press,
      excludeSemantics: true,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = row),
        onExit: (_) => setState(() => _hovered = _hovered == row ? null : _hovered),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: press,
          onSecondaryTapUp: widget.onMenu == null ? null : (details) => menu(details.globalPosition),
          onLongPressStart: widget.onMenu == null ? null : (details) => menu(details.globalPosition),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tint,
              border: Border(bottom: BorderSide(color: theme.separator, width: 0.5)),
            ),
            child: ColoredBox(
              color: color ?? const Color(0x00000000),
              child: DefaultTextStyle(
                style: theme.body,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                child: IconTheme(
                  data: IconThemeData(color: theme.secondaryText, size: theme.metrics.fontSize + 3),
                  child: _cells(widths, (column) => widget.cellBuilder(context, row, column)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = widget.columns;
        final fixed = columns.fold(_padding * 2 + _gap * (columns.length - 1), (sum, column) => sum + column.width);
        final width = math.max(fixed, constraints.maxWidth);
        final wide = columns.where((column) => column.expands).length;
        final widths = [for (final column in columns) column.width + (column.expands ? (width - fixed) / wide : 0)];
        final table = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: _headerHeight,
              decoration: BoxDecoration(
                color: theme.window,
                border: Border(bottom: BorderSide(color: theme.separator)),
              ),
              child: DefaultTextStyle(
                style: theme.small.copyWith(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                child: _cells(widths, (column) => Text(columns[column].label)),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _vertical,
                itemExtent: _rowHeight,
                itemCount: widget.rowCount,
                itemBuilder: (context, row) => _row(theme, widths, row),
              ),
            ),
          ],
        );
        return Focus(
          focusNode: _focus,
          autofocus: widget.autofocus,
          onKeyEvent: _onKey,
          onFocusChange: (value) => setState(() => _focused = value),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: widget.semanticLabel,
            child: ColoredBox(
              color: theme.content,
              child: SingleChildScrollView(
                controller: _horizontal,
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: width, child: table),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The mark at the start of a tree's row, which shows whether the row is open. It keeps its room when [open] is null.
class CortlandDisclosure extends StatelessWidget {
  const CortlandDisclosure({super.key, required this.open});

  final bool? open;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final size = theme.metrics.fontSize - 1;
    if (open == null) return SizedBox.square(dimension: size);
    return AnimatedRotation(
      turns: open! ? 0.25 : 0,
      duration: const Duration(milliseconds: 100),
      child: GlyphIcon(Glyph.right, color: theme.secondaryText, size: size),
    );
  }
}
