import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'contrast.dart';

import 'theme.dart';

/// Shows a short message at the bottom of the window, such as 'Saved', that goes away by itself.
///
/// A new message replaces the one on screen. With [actionLabel] and [onAction] it carries one button, such as
/// 'Undo'. [messageKey] goes to the message's text, so that tests can find it. Returns a function that hides the
/// message early.
///
/// Under a [CortlandToastHost] the message stays above pages that open or close after it. Without one it goes into
/// the window's overlay, where a page that opens later covers it.
VoidCallback showCortlandToast(
  BuildContext context, {
  required String message,
  Key? messageKey,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 4),
}) {
  final host = CortlandToastHost.maybeOf(context);
  if (host != null) {
    return host.show(
      context,
      message: message,
      messageKey: messageKey,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }
  final overlay = Overlay.of(context, rootOverlay: true);
  _current?.remove();
  late final OverlayEntry entry;
  void remove() {
    if (_current == entry) _current = null;
    if (entry.mounted) entry.remove();
  }

  // Taken now: the page that asked may close while the message is up.
  final themes = InheritedTheme.capture(from: context, to: overlay.context);
  entry = OverlayEntry(
    builder: (_) => _Toast(
      themes: themes,
      message: message,
      messageKey: messageKey,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
      onDone: remove,
    ),
  );
  _current = entry;
  overlay.insert(entry);
  return remove;
}

OverlayEntry? _current;

/// Keeps toasts above the app's pages, so that a page that opens or closes doesn't cover or remove them.
///
/// Put it above the [Navigator], for example in the app's `builder`. [CortlandToastHost.of] gives its state, which
/// shows and hides toasts like [showCortlandToast]; get it before an `await` to show a toast after the page that
/// asked for it has closed.
class CortlandToastHost extends StatefulWidget {
  const CortlandToastHost({super.key, required this.child});

  final Widget child;

  static CortlandToastHostState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<CortlandToastHostState>();

  static CortlandToastHostState of(BuildContext context) {
    final host = maybeOf(context);
    assert(host != null, 'No CortlandToastHost above this context.');
    return host!;
  }

  @override
  State<CortlandToastHost> createState() => CortlandToastHostState();
}

class CortlandToastHostState extends State<CortlandToastHost> {
  _Toast? _toast;
  var _serial = 0;
  final _clearances = <Object, ({double height, bool aboveKeyboard})>{};

  void _reserve(Object owner, double height, {required bool aboveKeyboard}) {
    final value = (height: height, aboveKeyboard: aboveKeyboard);
    if (_clearances[owner] == value) return;
    _clearances[owner] = value;
    if (_toast != null) setState(() {});
  }

  void _release(Object owner) {
    if (_clearances.remove(owner) != null && _toast != null && mounted) setState(() {});
  }

  /// Shows a message; see [showCortlandToast]. [context] gives the themes, and may be gone by the time it shows.
  VoidCallback show(
    BuildContext context, {
    required String message,
    Key? messageKey,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    final serial = ++_serial;
    void remove() {
      if (mounted && _serial == serial && _toast != null) setState(() => _toast = null);
    }

    final themes = context.mounted
        ? InheritedTheme.capture(from: context, to: this.context)
        : InheritedTheme.capture(from: this.context, to: this.context);
    setState(() {
      _toast = _Toast(
        key: ValueKey(serial),
        themes: themes,
        message: message,
        messageKey: messageKey,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
        onDone: remove,
      );
    });
    return remove;
  }

  /// Hides the message on screen, if any.
  void hide() {
    if (_toast != null) setState(() => _toast = null);
  }

  @override
  Widget build(BuildContext context) {
    var bar = 0.0;
    var sheet = 0.0;
    for (final c in _clearances.values) {
      if (c.aboveKeyboard) {
        sheet = math.max(sheet, c.height);
      } else {
        bar = math.max(bar, c.height);
      }
    }
    final toast = _toast;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (toast != null) _Clearance(bar: bar, sheet: sheet, child: toast),
      ],
    );
  }
}

class _Clearance extends InheritedWidget {
  const _Clearance({required this.bar, required this.sheet, required super.child});

  /// The tallest bar at the bottom of the window, which the keyboard covers.
  final double bar;

  /// The tallest panel at the bottom of the window, which rides on the keyboard.
  final double sheet;

  @override
  bool updateShouldNotify(_Clearance old) => bar != old.bar || sheet != old.sheet;
}

/// Keeps toasts of the [CortlandToastHost] above [child], a bar or panel at the bottom of the window.
///
/// [CortlandTabBar] and [showCortlandBottomSheet] use it already. Set [aboveKeyboard] for a panel that the
/// keyboard pushes up, rather than covers.
class CortlandToastClearance extends StatefulWidget {
  const CortlandToastClearance({super.key, this.aboveKeyboard = false, required this.child});

  final bool aboveKeyboard;
  final Widget child;

  @override
  State<CortlandToastClearance> createState() => _CortlandToastClearanceState();
}

class _CortlandToastClearanceState extends State<CortlandToastClearance> {
  CortlandToastHostState? _host;
  double? _height;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = CortlandToastHost.maybeOf(context);
    if (host != _host) {
      _host?._release(this);
      _host = host;
      _report();
    }
  }

  @override
  void didUpdateWidget(CortlandToastClearance old) {
    super.didUpdateWidget(old);
    if (old.aboveKeyboard != widget.aboveKeyboard) _report();
  }

  void _measured(double height) {
    if (height == _height) return;
    _height = height;
    // Told after the frame: the host may not rebuild while this is being laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _report();
    });
  }

  void _report() {
    final height = _height;
    if (height != null) _host?._reserve(this, height, aboveKeyboard: widget.aboveKeyboard);
  }

  @override
  void dispose() {
    _host?._release(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SizeReporter(onHeight: _measured, child: widget.child);
}

class _SizeReporter extends SingleChildRenderObjectWidget {
  const _SizeReporter({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSizeReporter(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderSizeReporter renderObject) => renderObject.onHeight = onHeight;
}

class _RenderSizeReporter extends RenderProxyBox {
  _RenderSizeReporter(this.onHeight);

  ValueChanged<double> onHeight;

  @override
  void performLayout() {
    super.performLayout();
    onHeight(size.height);
  }
}

/// [accent], mixed towards [foreground] until it reads on [background] (contrast 4.5:1).
Color _readable(Color accent, Color background, Color foreground) {
  for (var t = 0.0; t < 1; t += 0.1) {
    final color = Color.lerp(accent, foreground, t)!;
    if (contrastRatio(color, background) >= 4.5) return color;
  }
  return foreground;
}

class _Toast extends StatefulWidget {
  const _Toast({
    super.key,
    required this.themes,
    required this.message,
    required this.messageKey,
    required this.actionLabel,
    required this.onAction,
    required this.duration,
    required this.onDone,
  });

  final CapturedThemes themes;
  final String message;
  final Key? messageKey;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onDone);
  }

  @override
  void dispose() {
    // Cancelled with the window too, so that no timer outlives it.
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.themes.wrap(
    Builder(
      builder: (context) {
        final theme = CortlandTheme.of(context);
        final dark = theme.brightness == Brightness.dark;
        final background = dark ? const Color(0xFFE8E8EC) : const Color(0xFF2C2C2E);
        final foreground = dark ? const Color(0xFF1D1D1F) : const Color(0xFFF5F5F7);
        final action = widget.actionLabel;
        final keyboard = MediaQuery.viewInsetsOf(context).bottom;
        final clearance = context.dependOnInheritedWidgetOfExactType<_Clearance>();
        final bottom = math.max(
          MediaQuery.paddingOf(context).bottom + keyboard,
          math.max(clearance?.bar ?? 0, keyboard + (clearance?.sheet ?? 0)),
        );
        return Positioned(
          left: 16,
          right: 16,
          bottom: bottom + 20,
          child: Center(
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 520),
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(theme.metrics.controlRadius + 6),
                  boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 18, offset: Offset(0, 6))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          widget.message,
                          key: widget.messageKey,
                          style: theme.body.copyWith(color: foreground),
                        ),
                      ),
                    ),
                    if (action != null && widget.onAction != null)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          widget.onDone();
                          widget.onAction!();
                        },
                        child: Semantics(
                          button: true,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Text(
                              action,
                              style: theme.body.copyWith(
                                color: _readable(theme.accent, background, foreground),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 6),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
