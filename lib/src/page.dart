import 'package:flutter/widgets.dart';

import 'divider.dart';
import 'surface.dart';
import 'theme.dart';

/// A page that fills the window. Keeps its content clear of the notch and the on-screen keyboard.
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
    final page = CortlandSurface(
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
class CortlandTopBar extends StatelessWidget {
  const CortlandTopBar({super.key, this.leading, this.title, this.actions = const []});

  final Widget? leading;
  final Widget? title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: theme.metrics.controlHeight + 8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            // The sides are equally wide while there is room, so that the title is in the middle.
            child: Row(
              children: [
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: leading),
                ),
                if (title != null)
                  Expanded(
                    flex: 2,
                    child: Center(
                      child: Semantics(
                        header: true,
                        child: DefaultTextStyle(
                          style: theme.heading,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          child: title!,
                        ),
                      ),
                    ),
                  ),
                if (title == null)
                  Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: actions)
                else
                  Expanded(
                    child: Row(mainAxisAlignment: MainAxisAlignment.end, spacing: 4, children: actions),
                  ),
              ],
            ),
          ),
        ),
        const CortlandDivider(),
      ],
    );
  }
}
