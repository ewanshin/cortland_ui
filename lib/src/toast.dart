import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'clearance.dart';
import 'contrast.dart';
import 'messages.dart';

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

class CortlandToastHostState extends State<CortlandToastHost> with CortlandClearanceHost<CortlandToastHost> {
  _Toast? _toast;
  var _serial = 0;

  @override
  bool get showsMessage => _toast != null;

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
    final (bar, sheet) = (barClearance, sheetClearance);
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

  final double bar;
  final double sheet;

  @override
  bool updateShouldNotify(_Clearance old) => bar != old.bar || sheet != old.sheet;
}

/// The old name of [CortlandMessagesClearance], until the toast host goes.
typedef CortlandToastClearance = CortlandMessagesClearance;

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
