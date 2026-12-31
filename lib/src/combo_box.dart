import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'glyphs.dart';
import 'pressable.dart';
import 'theme.dart';

/// Lets the user pick one item from a menu.
///
/// The menu opens with the current item on top of the button. Supports the arrow keys,
/// Home, End, Enter, Esc and type-to-find. Disabled when [onChanged] is null. Picking an item calls [onChanged],
/// even when it is the current one.
class CortlandComboBox<T> extends StatefulWidget {
  const CortlandComboBox({
    super.key,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.placeholder = '',
    this.focusNode,
    this.semanticLabel,
    this.itemSection,
  });

  /// When null or not in [items], [placeholder] is shown.
  final T? value;
  final List<T> items;
  final String Function(T item) itemLabel;
  final ValueChanged<T>? onChanged;
  final String placeholder;
  final FocusNode? focusNode;
  final String? semanticLabel;

  /// Puts items under headings in the menu. Items next to each other with the same section share one heading,
  /// which can't be picked, and are indented under it. Null for an item without a heading.
  final String? Function(T item)? itemSection;

  @override
  State<CortlandComboBox<T>> createState() => _CortlandComboBoxState<T>();
}

class _CortlandComboBoxState<T> extends State<CortlandComboBox<T>> {
  bool _open = false;

  bool get _enabled => widget.onChanged != null && widget.items.isNotEmpty;
  int get _index {
    final value = widget.value;
    return value == null ? -1 : widget.items.indexOf(value);
  }

  Future<void> _show() async {
    if (_open || !_enabled) return;
    final navigator = Navigator.of(context);
    final button = context.findRenderObject()! as RenderBox;
    final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
    final items = widget.items;
    setState(() => _open = true);
    final chosen = await navigator.push(
      _MenuRoute(
        anchor: button.localToGlobal(Offset.zero, ancestor: overlay) & button.size,
        labels: [for (final item in items) widget.itemLabel(item)],
        sections: [for (final item in items) widget.itemSection?.call(item)],
        selected: _index,
        themes: InheritedTheme.capture(from: context, to: navigator.context),
        theme: CortlandTheme.of(context),
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    // Like Flutter's dropdown button, picking the current item reports it too.
    if (chosen != null) widget.onChanged?.call(items[chosen]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final metrics = theme.metrics;
    final index = _index;
    Widget label(String text, Color color) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.body.copyWith(color: color),
    );
    return MergeSemantics(
      child: Semantics(
        label: widget.semanticLabel,
        button: true,
        enabled: _enabled,
        expanded: _open,
        onTap: _enabled ? _show : null,
        child: CallbackShortcuts(
          bindings: {
            if (_enabled) const SingleActivator(LogicalKeyboardKey.arrowDown): _show,
            if (_enabled) const SingleActivator(LogicalKeyboardKey.arrowUp): _show,
          },
          child: Pressable(
            onPressed: _enabled ? _show : null,
            focusNode: widget.focusNode,
            builder: (context, state) => Opacity(
              opacity: _enabled ? 1 : 0.4,
              child: FocusRing(
                visible: state.focused,
                color: theme.accent,
                radius: metrics.controlRadius,
                child: Container(
                  constraints: BoxConstraints(minHeight: metrics.controlHeight),
                  padding: const EdgeInsets.fromLTRB(10, 2, 4, 2),
                  decoration: controlDecoration(theme, pressed: state.pressed),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Sized to the widest item, so that the button keeps its width when the value changes.
                      Flexible(
                        child: IndexedStack(
                          alignment: Alignment.centerLeft,
                          index: index + 1,
                          children: [
                            label(widget.placeholder, theme.secondaryText),
                            for (final item in widget.items) label(widget.itemLabel(item), theme.text),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: metrics.controlHeight - 8,
                        height: metrics.controlHeight - 8,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: theme.accent,
                          borderRadius: BorderRadius.circular(metrics.controlRadius - 2),
                        ),
                        child: GlyphIcon(Glyph.upDown, color: theme.onAccent, size: metrics.fontSize - 1),
                      ),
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

const _menuPadding = 5.0;
const _checkWidth = 24.0;
const _screenMargin = 8.0;
const _sectionIndent = 12.0;

/// Whether item [index] starts a new heading.
bool _startsSection(List<String?> sections, int index) =>
    sections[index] != null && (index == 0 || sections[index - 1] != sections[index]);

/// The menu row of item [index], counting the headings above it.
int _rowOf(List<String?> sections, int index) {
  var row = index;
  for (var i = 0; i <= index && i < sections.length; i++) {
    if (_startsSection(sections, i)) row++;
  }
  return row;
}

class _MenuRoute extends PopupRoute<int> {
  _MenuRoute({
    required this.anchor,
    required this.labels,
    required this.sections,
    required this.selected,
    required this.themes,
    required this.theme,
  });

  final Rect anchor;
  final List<String> labels;
  final List<String?> sections;
  final int selected;
  final CapturedThemes themes;
  final CortlandThemeData theme;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => null;
  @override
  Duration get transitionDuration => Duration.zero;
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 100);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      themes.wrap(
        LayoutBuilder(
          builder: (context, constraints) {
            final scaled = MediaQuery.textScalerOf(context).scale(theme.metrics.fontSize) * 1.3 + 6;
            final itemHeight = math.max(theme.metrics.controlHeight, scaled);
            final row = labels.isEmpty ? 0 : _rowOf(sections, math.max(selected, 0));
            return CustomSingleChildLayout(
              delegate: _MenuLayout(anchor: anchor, selectedCenter: _menuPadding + (row + 0.5) * itemHeight),
              child: FadeTransition(
                opacity: animation,
                child: _Menu(
                  labels: labels,
                  sections: sections,
                  selected: selected,
                  itemHeight: itemHeight,
                  viewport: constraints.maxHeight - 2 * _screenMargin - 2 * _menuPadding,
                ),
              ),
            );
          },
        ),
      );
}

class _MenuLayout extends SingleChildLayoutDelegate {
  const _MenuLayout({required this.anchor, required this.selectedCenter});

  final Rect anchor;
  final double selectedCenter;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final maxWidth = math.max(0.0, constraints.maxWidth - 2 * _screenMargin);
    return BoxConstraints(
      minWidth: math.min(anchor.width + _checkWidth, maxWidth),
      maxWidth: maxWidth,
      maxHeight: math.max(0.0, constraints.maxHeight - 2 * _screenMargin),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    double fit(double wanted, double child, double available) =>
        wanted.clamp(_screenMargin, math.max(_screenMargin, available - child - _screenMargin));
    // Shifted left by the check mark's width, to line the menu's text up with the button's.
    return Offset(
      fit(anchor.left + 10 - _menuPadding - _checkWidth, childSize.width, size.width),
      fit(anchor.center.dy - selectedCenter, childSize.height, size.height),
    );
  }

  @override
  bool shouldRelayout(_MenuLayout oldDelegate) =>
      anchor != oldDelegate.anchor || selectedCenter != oldDelegate.selectedCenter;
}

class _Menu extends StatefulWidget {
  const _Menu({
    required this.labels,
    required this.sections,
    required this.selected,
    required this.itemHeight,
    required this.viewport,
  });

  final List<String> labels;
  final List<String?> sections;
  final int selected;
  final double itemHeight;
  final double viewport;

  @override
  State<_Menu> createState() => _MenuState();
}

class _MenuState extends State<_Menu> {
  late int _highlighted = widget.selected;
  late final ScrollController _scroll = ScrollController(initialScrollOffset: _offsetToShow(widget.selected, 0));
  Size? _screen;
  String _typed = '';
  Timer? _typedReset;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Resizing the window moves the button, so close the menu.
    final screen = MediaQuery.sizeOf(context);
    if (_screen != null && _screen != screen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _close();
      });
    }
    _screen = screen;
  }

  @override
  void dispose() {
    _typedReset?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _close([int? index]) {
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop(index);
  }

  double _offsetToShow(int index, double current) {
    final labels = widget.labels;
    final rows = labels.isEmpty ? 0 : _rowOf(widget.sections, labels.length - 1) + 1;
    final max = math.max(0.0, rows * widget.itemHeight - widget.viewport);
    final top = labels.isEmpty ? 0.0 : _rowOf(widget.sections, math.max(index, 0)) * widget.itemHeight;
    final lowest = top + widget.itemHeight - widget.viewport;
    return (lowest > top ? top : current.clamp(lowest, top)).clamp(0.0, max);
  }

  void _highlight(int index) {
    setState(() => _highlighted = index.clamp(0, widget.labels.length - 1));
    if (_scroll.hasClients) _scroll.jumpTo(_offsetToShow(_highlighted, _scroll.offset));
  }

  void _type(String character) {
    _typedReset?.cancel();
    _typedReset = Timer(const Duration(milliseconds: 800), () => _typed = '');
    _typed += character.toLowerCase();
    final index = widget.labels.indexWhere((label) => label.toLowerCase().startsWith(_typed));
    if (index >= 0) _highlight(index);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final last = widget.labels.length - 1;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _highlight(_highlighted + 1);
      case LogicalKeyboardKey.arrowUp:
        _highlight(_highlighted < 0 ? last : _highlighted - 1);
      case LogicalKeyboardKey.home:
        _highlight(0);
      case LogicalKeyboardKey.end:
        _highlight(last);
      case LogicalKeyboardKey.escape || LogicalKeyboardKey.tab:
        _close();
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter:
        if (event is KeyDownEvent) _close(_highlighted < 0 ? null : _highlighted);
      case LogicalKeyboardKey.space when _typed.isEmpty:
        if (event is KeyDownEvent) _close(_highlighted < 0 ? null : _highlighted);
      default:
        final keyboard = HardwareKeyboard.instance;
        final character = event.character;
        if (character == null || character.isEmpty || keyboard.isControlPressed || keyboard.isMetaPressed) {
          return KeyEventResult.ignored;
        }
        _type(character);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final radius = theme.metrics.controlRadius;
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.menu,
          borderRadius: BorderRadius.circular(radius + 3),
          border: Border.all(color: theme.controlBorder, width: 0.5),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 6))],
        ),
        child: IntrinsicWidth(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.all(_menuPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, label) in widget.labels.indexed) ...[
                  if (_startsSection(widget.sections, index)) _heading(theme, widget.sections[index]!),
                  Semantics(
                    button: true,
                    selected: index == widget.selected,
                    onTap: () => _close(index),
                    child: MouseRegion(
                      onHover: (_) {
                        if (_highlighted != index) setState(() => _highlighted = index);
                      },
                      child: GestureDetector(
                        excludeFromSemantics: true,
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _close(index),
                        child: _item(theme, index, label),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(CortlandThemeData theme, String section) => Semantics(
    header: true,
    child: Container(
      height: widget.itemHeight,
      padding: const EdgeInsets.only(left: _checkWidth, right: 12),
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        section,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.body.copyWith(color: theme.secondaryText, fontWeight: FontWeight.w600),
      ),
    ),
  );

  Widget _item(CortlandThemeData theme, int index, String label) {
    final highlighted = index == _highlighted;
    final indent = widget.sections[index] != null ? _sectionIndent : 0.0;
    final color = highlighted ? theme.onAccent : theme.text;
    return Container(
      height: widget.itemHeight,
      padding: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: highlighted ? theme.accent : null,
        borderRadius: BorderRadius.circular(theme.metrics.controlRadius - 1),
      ),
      child: Row(
        children: [
          SizedBox(
            width: _checkWidth,
            child: index == widget.selected
                ? Center(
                    child: GlyphIcon(Glyph.check, color: color, size: theme.metrics.fontSize - 2),
                  )
                : null,
          ),
          SizedBox(width: indent),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.body.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
