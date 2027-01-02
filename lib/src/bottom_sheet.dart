import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'surface.dart';
import 'theme.dart';
import 'messages.dart';

/// Slides a panel up from the bottom of the screen, as on a phone. Closes with Esc, a tap above it, or a
/// downward swipe, and then completes with null.
///
/// For a panel in the middle of a larger window, use [showCortlandSheet].
Future<T?> showCortlandBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  return navigator.push<T>(
    PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: dismissible,
      barrierColor: const Color(0x33000000),
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (context, animation, _) => themes.wrap(_BottomSheet(dismissible: dismissible, builder: builder)),
      transitionsBuilder: (context, animation, _, child) => SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  );
}

class _BottomSheet extends StatefulWidget {
  const _BottomSheet({required this.dismissible, required this.builder});

  final bool dismissible;
  final WidgetBuilder builder;

  @override
  State<_BottomSheet> createState() => _BottomSheetState();
}

class _BottomSheetState extends State<_BottomSheet> {
  double _drag = 0;

  void _close() => Navigator.maybePop(context);

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final media = MediaQuery.of(context);
    final radius = Radius.circular(theme.metrics.controlRadius + 8);
    return Shortcuts(
      shortcuts: const {SingleActivator(LogicalKeyboardKey.escape): DismissIntent()},
      child: Actions(
        actions: {DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) => widget.dismissible ? _close() : null)},
        child: Focus(
          autofocus: true,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Transform.translate(
                  offset: Offset(0, _drag),
                  child: Padding(
                    padding: EdgeInsets.only(top: media.padding.top + 24, bottom: media.viewInsets.bottom),
                    child: Semantics(
                      scopesRoute: true,
                      explicitChildNodes: true,
                      child: CortlandMessagesClearance(
                        aboveKeyboard: true,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 640),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.vertical(top: radius),
                              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 24)],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.vertical(top: radius),
                              child: CortlandSurface(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onVerticalDragUpdate: widget.dismissible
                                          ? (d) =>
                                                setState(() => _drag = (_drag + d.delta.dy).clamp(0, double.infinity))
                                          : null,
                                      onVerticalDragEnd: widget.dismissible
                                          ? (d) {
                                              if (_drag > 80 || d.primaryVelocity! > 700) {
                                                _close();
                                              } else {
                                                setState(() => _drag = 0);
                                              }
                                            }
                                          : null,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        child: Center(
                                          child: Container(
                                            width: 36,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              color: theme.controlBorder,
                                              borderRadius: BorderRadius.circular(3),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Flexible(child: SafeArea(top: false, child: widget.builder(context))),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
