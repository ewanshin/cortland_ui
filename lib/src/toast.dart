import 'dart:async';

import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Shows a short message at the bottom of the window, such as 'Saved', that goes away by itself.
///
/// A new message replaces the one on screen. With [actionLabel] and [onAction] it carries one button, such as
/// 'Undo'. [messageKey] goes to the message's text, so that tests can find it. Returns a function that hides the
/// message early.
VoidCallback showCortlandToast(
  BuildContext context, {
  required String message,
  Key? messageKey,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 4),
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _current?.remove();
  late final OverlayEntry entry;
  void remove() {
    if (_current == entry) _current = null;
    if (entry.mounted) entry.remove();
  }

  entry = OverlayEntry(
    builder: (_) => _Toast(
      themes: InheritedTheme.capture(from: context, to: overlay.context),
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

class _Toast extends StatefulWidget {
  const _Toast({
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
        final bottom = MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom;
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
                              style: theme.body.copyWith(color: theme.accent, fontWeight: FontWeight.w600),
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
