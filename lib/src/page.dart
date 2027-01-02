import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'divider.dart';
import 'surface.dart';
import 'theme.dart';

/// A page that fills the window. Keeps its content clear of the notch and the on-screen keyboard. A tap on the
/// status bar scrolls the page's primary scroll view (a list without its own controller) to the top.
class CortlandPage extends StatelessWidget {
  const CortlandPage({
    super.key,
    this.topBar,
    this.drawer,
    this.drawerOpen = false,
    this.onDrawerClosed,
    this.onDrawerOpened,
    this.drawerCloseLabel,
    required this.child,
  });

  /// Usually a [CortlandTopBar].
  final Widget? topBar;

  /// Slides in from the left over the page while [drawerOpen]. For navigation in a narrow window.
  final Widget? drawer;
  final bool drawerOpen;

  /// The user wants to close the drawer. Set [drawerOpen] to false then.
  final VoidCallback? onDrawerClosed;

  /// The user swipes in from the left edge. Null turns that off.
  final VoidCallback? onDrawerOpened;

  /// What screen readers call the area beside the open drawer, which closes it.
  final String? drawerCloseLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final page = _StatusBarTap(
      child: CortlandSurface(
        child: Padding(
          padding: MediaQuery.viewInsetsOf(context),
          child: MediaQuery.removeViewInsets(
            context: context,
            removeBottom: true,
            child: SafeArea(
              // The keyboard covers the area that is kept free otherwise.
              bottom: MediaQuery.viewInsetsOf(context).bottom == 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ?topBar,
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (drawer == null) return page;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: drawerOpen,
          child: ExcludeFocus(excluding: drawerOpen, child: page),
        ),
        if (!drawerOpen && onDrawerOpened != null)
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: MediaQuery.paddingOf(context).left + 20,
              height: double.infinity,
              child: _Swipe(direction: 1, onSwipe: onDrawerOpened!),
            ),
          ),
        _Drawer(open: drawerOpen, onClosed: onDrawerClosed ?? () {}, closeLabel: drawerCloseLabel, child: drawer!),
      ],
    );
  }
}

/// Reports a drag to the left (-1) or to the right (1).
class _Swipe extends StatefulWidget {
  const _Swipe({required this.direction, required this.onSwipe, this.child});

  final int direction;
  final VoidCallback onSwipe;
  final Widget? child;

  @override
  State<_Swipe> createState() => _SwipeState();
}

class _SwipeState extends State<_Swipe> {
  double _way = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    onHorizontalDragStart: (_) => _way = 0,
    onHorizontalDragUpdate: (details) => _way += details.primaryDelta! * widget.direction,
    onHorizontalDragEnd: (details) {
      // Far enough, or a quick move that did not turn back.
      if (_way > 60 || (_way > 0 && details.primaryVelocity! * widget.direction > 300)) widget.onSwipe();
    },
    child: widget.child,
  );
}

class _Drawer extends StatefulWidget {
  const _Drawer({required this.open, required this.onClosed, this.closeLabel, required this.child});

  final bool open;
  final VoidCallback onClosed;
  final String? closeLabel;
  final Widget child;

  @override
  State<_Drawer> createState() => _DrawerState();
}

class _DrawerState extends State<_Drawer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: widget.open ? 1 : 0,
  );
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  @override
  void didUpdateWidget(_Drawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open != oldWidget.open) widget.open ? _controller.forward() : _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      if (_controller.isDismissed) return const SizedBox.shrink();
      return _Swipe(
        direction: -1,
        onSwipe: widget.onClosed,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              container: widget.closeLabel != null,
              button: widget.closeLabel != null,
              label: widget.closeLabel,
              onTap: widget.closeLabel == null ? null : widget.onClosed,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: widget.onClosed,
                child: FadeTransition(
                  opacity: _curve,
                  child: const ColoredBox(color: Color(0x4D000000)),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: SlideTransition(
                position: Tween(begin: const Offset(-1, 0), end: Offset.zero).animate(_curve),
                child: SizedBox(
                  width: (MediaQuery.sizeOf(context).width - 56).clamp(0, 320),
                  height: double.infinity,
                  child: CortlandSurface(
                    color: CortlandTheme.of(context).sidebar,
                    child: SafeArea(right: false, child: widget.child),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// The bar at the top of a [CortlandPage], with the title in the middle.
///
/// [leading] and [actions] take the room they need. The title stays in the middle of the bar while that leaves it
/// clear of them, moves aside when it doesn't, and is shortened when it is too long. [subtitle] goes under the title,
/// and [bottom], such as a search field or a segmented control, under both.
class CortlandTopBar extends StatelessWidget {
  const CortlandTopBar({super.key, this.leading, this.title, this.subtitle, this.actions = const [], this.bottom});

  final Widget? leading;
  final Widget? title;
  final Widget? subtitle;
  final List<Widget> actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final middle = title == null && subtitle == null
        ? null
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (title != null)
                Semantics(
                  header: true,
                  child: DefaultTextStyle(
                    style: theme.heading,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    child: title!,
                  ),
                ),
              if (subtitle != null)
                DefaultTextStyle(
                  style: theme.small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  child: subtitle!,
                ),
            ],
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: _TopBarRow(
            minHeight: theme.metrics.controlHeight + 4,
            children: [
              leading ?? const SizedBox.shrink(),
              middle ?? const SizedBox.shrink(),
              Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: actions),
            ],
          ),
        ),
        if (bottom != null) Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 6), child: bottom),
        const CortlandDivider(),
      ],
    );
  }
}

/// Lays out the leading widget, the title and the actions of a [CortlandTopBar] in one row.
class _TopBarRow extends MultiChildRenderObjectWidget {
  const _TopBarRow({required this.minHeight, required super.children});

  final double minHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTopBarRow(minHeight, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderTopBarRow renderObject) => renderObject
    ..minHeight = minHeight
    ..textDirection = Directionality.of(context);
}

class _TopBarParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderTopBarRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TopBarParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TopBarParentData> {
  _RenderTopBarRow(this._minHeight, this._textDirection);

  /// The space between the title and the widgets beside it.
  static const _gap = 8.0;

  double _minHeight;
  set minHeight(double value) {
    if (value == _minHeight) return;
    _minHeight = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TopBarParentData) child.parentData = _TopBarParentData();
  }

  (RenderBox, RenderBox, RenderBox) get _slots {
    final leading = firstChild!;
    final middle = childAfter(leading)!;
    return (leading, middle, childAfter(middle)!);
  }

  /// The sizes of the three parts for [width], laid out by [layout].
  (Size, Size, Size) _measure(double width, Size Function(RenderBox, BoxConstraints) layout) {
    final (leading, middle, trailing) = _slots;
    final l = layout(leading, BoxConstraints(maxWidth: width));
    final t = layout(trailing, BoxConstraints(maxWidth: math.max(0, width - l.width)));
    final m = layout(middle, BoxConstraints(maxWidth: math.max(0, width - l.width - t.width - 2 * _gap)));
    return (l, m, t);
  }

  double _height((Size, Size, Size) sizes) =>
      [_minHeight, sizes.$1.height, sizes.$2.height, sizes.$3.height].reduce(math.max);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final sizes = _measure(constraints.maxWidth, (child, c) => child.getDryLayout(c));
    return constraints.constrain(Size(constraints.maxWidth, _height(sizes)));
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final (l, m, t) = _measure(width, (child, c) {
      child.layout(c, parentUsesSize: true);
      return child.size;
    });
    size = constraints.constrain(Size(width, _height((l, m, t))));
    // In the middle of the bar, unless that would run into the widgets beside it.
    final start = l.width + _gap;
    final end = width - t.width - _gap - m.width;
    final middleX = ((width - m.width) / 2).clamp(start, math.max(start, end)).toDouble();
    final (leading, middle, trailing) = _slots;
    double top(Size s) => (size.height - s.height) / 2;
    final rtl = _textDirection == TextDirection.rtl;
    double x(double ltr, Size s) => rtl ? width - ltr - s.width : ltr;
    (leading.parentData! as _TopBarParentData).offset = Offset(x(0, l), top(l));
    (middle.parentData! as _TopBarParentData).offset = Offset(x(middleX, m), top(m));
    (trailing.parentData! as _TopBarParentData).offset = Offset(x(width - t.width, t), top(t));
  }

  @override
  double computeMinIntrinsicHeight(double width) => computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _height(_measure(width, (child, c) => child.getDryLayout(c)));

  @override
  double computeMinIntrinsicWidth(double height) => _sumWidths((child) => child.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) => _sumWidths((child) => child.getMaxIntrinsicWidth(height));

  double _sumWidths(double Function(RenderBox) width) {
    final (leading, middle, trailing) = _slots;
    return width(leading) + width(middle) + width(trailing) + 2 * _gap;
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Scrolls the primary scroll view to the top when the system reports a tap on the status bar, as the platform
/// pages do. Only the page in front reacts: it must be hit at the top left corner, under the status bar.
class _StatusBarTap extends StatefulWidget {
  const _StatusBarTap({required this.child});

  final Widget child;

  @override
  State<_StatusBarTap> createState() => _StatusBarTapState();
}

class _StatusBarTapState extends State<_StatusBarTap> with WidgetsBindingObserver {
  final _statusBar = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void activate() {
    super.activate();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void deactivate() {
    WidgetsBinding.instance.removeObserver(this);
    super.deactivate();
  }

  @override
  void handleStatusBarTap() {
    super.handleStatusBarTap();
    final controller = PrimaryScrollController.maybeOf(context);
    if (controller == null || !controller.hasClients || !_inFront()) return;
    controller.animateTo(0, duration: const Duration(milliseconds: 500), curve: Curves.linearToEaseOut);
  }

  bool _inFront() {
    final target = _statusBar.currentContext?.findRenderObject();
    if (target == null) return false;
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, Offset.zero, View.of(context).viewId);
    return result.path.any((entry) => entry.target == target);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: MediaQuery.paddingOf(context).top,
        child: MetaData(key: _statusBar, behavior: HitTestBehavior.translucent, child: const SizedBox.expand()),
      ),
    ],
  );
}
