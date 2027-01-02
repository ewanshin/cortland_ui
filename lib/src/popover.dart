import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'surface.dart';
import 'theme.dart';

/// Places a popover next to an anchor: below it, or above when there is more room there, and pushed into the
/// window. [avoid] is the edge the popover must keep out of, such as the keyboard and the notch; it keeps
/// [margin] more from it.
class CortlandPopoverLayout extends SingleChildLayoutDelegate {
  CortlandPopoverLayout({
    required this.anchor,
    required this.maxWidth,
    this.gap = 6,
    this.margin = 16,
    this.avoid = EdgeInsets.zero,
  });

  /// The anchor, in the overlay's coordinates.
  final Rect anchor;
  final double maxWidth;
  final double gap;
  final double margin;
  final EdgeInsets avoid;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final room = constraints.maxWidth - avoid.horizontal - margin * 2;
    final width = maxWidth < room ? maxWidth : room;
    final height = constraints.maxHeight - avoid.vertical - margin * 2;
    return BoxConstraints(
      minWidth: width < 0 ? 0 : width,
      maxWidth: width < 0 ? 0 : width,
      maxHeight: height < 0 ? 0 : height,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final minLeft = avoid.left + margin;
    final minTop = avoid.top + margin;
    final maxRight = size.width - avoid.right - margin;
    final maxBottom = size.height - avoid.bottom - margin;

    var left = anchor.left;
    final maxLeft = maxRight - childSize.width;
    if (left > maxLeft) left = maxLeft;
    if (left < minLeft) left = minLeft;

    final below = maxBottom - anchor.bottom - gap;
    final above = anchor.top - gap - minTop;
    var top = (below < childSize.height && above > below) ? anchor.top - gap - childSize.height : anchor.bottom + gap;
    // With room neither above nor below, push it into the window (less the keyboard and the notch).
    final maxTop = maxBottom - childSize.height;
    if (top > maxTop) top = maxTop;
    if (top < minTop) top = minTop;
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(CortlandPopoverLayout old) =>
      old.anchor != anchor || old.maxWidth != maxWidth || old.gap != gap || old.margin != margin || old.avoid != avoid;
}

/// A panel that floats below [child], drawn in the overlay so that it does not push the page around.
///
/// The parent opens and closes it with [open]. The popover calls [onClose] on a tap outside, on Esc inside it,
/// and when a list around [child] scrolls.
class CortlandPopover extends StatefulWidget {
  const CortlandPopover({
    super.key,
    required this.open,
    required this.onClose,
    required this.popover,
    required this.child,
    this.maxWidth = 300,
    this.groupId,
  });

  final bool open;
  final VoidCallback onClose;

  /// What the panel shows.
  final Widget popover;
  final Widget child;
  final double maxWidth;

  /// Taps on any [TapRegion] with this group, such as the other field of a pair, do not count as outside.
  final Object? groupId;

  @override
  State<CortlandPopover> createState() => _CortlandPopoverState();
}

class _CortlandPopoverState extends State<CortlandPopover> {
  final _controller = OverlayPortalController();
  final Object _ownGroup = Object();
  ScrollPosition? _position;

  Object get _group => widget.groupId ?? _ownGroup;

  @override
  void initState() {
    super.initState();
    // The portal stays shown and a closed popover draws nothing: [open] changes during the parent's build,
    // where OverlayPortalController.show() and hide() cannot be called.
    _controller.show();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncScroll();
  }

  @override
  void didUpdateWidget(CortlandPopover old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open) _syncScroll();
  }

  void _syncScroll() {
    final next = widget.open ? Scrollable.maybeOf(context)?.position : null;
    if (identical(next, _position)) return;
    _position?.removeListener(_onScroll);
    _position = next;
    _position?.addListener(_onScroll);
  }

  void _onScroll() {
    if (widget.open) widget.onClose();
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final radius = BorderRadius.circular(theme.metrics.controlRadius + 6);
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _controller,
      overlayChildBuilder: (overlayContext, info) {
        if (!widget.open) return const SizedBox.shrink();
        // The child's laid-out transform, so that the panel follows layout changes without a rebuild.
        final anchor = MatrixUtils.transformRect(info.childPaintTransform, Offset.zero & info.childSize);
        // Keep clear of the keyboard (viewInsets; iOS shows it only there) and the notch (viewPadding). The
        // keyboard covers the bottom safe area, so each side takes the larger.
        final insets = MediaQuery.viewInsetsOf(overlayContext);
        final padding = MediaQuery.viewPaddingOf(overlayContext);
        final avoid = EdgeInsets.fromLTRB(
          math.max(insets.left, padding.left),
          math.max(insets.top, padding.top),
          math.max(insets.right, padding.right),
          math.max(insets.bottom, padding.bottom),
        );
        return SizedBox.expand(
          child: CustomSingleChildLayout(
            delegate: CortlandPopoverLayout(anchor: anchor, maxWidth: widget.maxWidth, avoid: avoid),
            child: TapRegion(
              groupId: _group,
              onTapOutside: (_) => widget.onClose(),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: theme.controlBorder, width: 0.5),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))],
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: CortlandSurface(
                    color: theme.menu,
                    child: Shortcuts(
                      shortcuts: const {SingleActivator(LogicalKeyboardKey.escape): DismissIntent()},
                      child: Actions(
                        actions: {DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) => widget.onClose())},
                        child: widget.popover,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: TapRegion(groupId: _group, child: widget.child),
    );
  }
}
