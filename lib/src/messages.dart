import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'clearance.dart';
import 'surface.dart';
import 'theme.dart';

/// Shows short messages at the bottom of [child].
///
/// Put it once around the app's navigator, for example in the `builder` of the app widget, so that messages show
/// above dialogs too. Then call `CortlandMessages.of(context).show('Saved')`. Messages stay above pages that open or
/// close after them, and above a [CortlandTabBar] or an open bottom sheet (see [CortlandMessagesClearance]). Take
/// the state with [maybeOf] before an `await` to show a message after the page that asked has closed.
class CortlandMessages extends StatefulWidget {
  const CortlandMessages({super.key, required this.child});

  final Widget child;

  static CortlandMessagesState of(BuildContext context) => maybeOf(context)!;

  /// The host above [context], or null without one.
  static CortlandMessagesState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<CortlandMessagesState>();

  @override
  State<CortlandMessages> createState() => CortlandMessagesState();
}

typedef _Message = ({String text, Key? messageKey, Duration duration, String? actionLabel, VoidCallback? onAction});

class CortlandMessagesState extends State<CortlandMessages> with CortlandClearanceHost<CortlandMessages> {
  _Message? _message;
  Timer? _timer;

  /// Comes after the one that is shown.
  _Message? _next;

  @override
  bool get showsMessage => _message != null;

  /// Shows [text] for a while. It takes the place of a message that is still there, or with [waits] comes after it.
  /// [messageKey] goes to the text, so that tests can find it.
  void show(
    String text, {
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
    bool waits = false,
    Key? messageKey,
  }) {
    final message = (
      text: text,
      messageKey: messageKey,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
    if (waits && _message != null) {
      _next = message;
    } else {
      _set(message);
    }
  }

  /// Takes away the message, and one that waits.
  void hide() {
    _next = null;
    _set(null);
  }

  void _set(_Message? message) {
    _timer?.cancel();
    _timer = message == null ? null : Timer(message.duration, _advance);
    if (mounted) setState(() => _message = message);
  }

  void _advance() {
    final next = _next;
    _next = null;
    _set(next);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final insets = MediaQuery.viewInsetsOf(context);
    // Above the keyboard and the safe area as before, and above bars and panels at the bottom.
    final bottom = math.max(
      insets.bottom + math.max(padding.bottom, 20),
      math.max(barClearance, insets.bottom + sheetClearance) + 20,
    );
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              insets.left + math.max(padding.left, 20),
              insets.top + math.max(padding.top, 20),
              insets.right + math.max(padding.right, 20),
              bottom,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: switch (_message) {
                  null => const SizedBox.shrink(),
                  final message => _MessageBox(
                    key: ObjectKey(message),
                    message: message,
                    onAction: () {
                      _advance();
                      message.onAction?.call();
                    },
                  ),
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Keeps the messages of [CortlandMessages] above [child], a bar or panel at the bottom of the window.
///
/// [CortlandTabBar] and `showCortlandBottomSheet` use it already. Set [aboveKeyboard] for a panel that the keyboard
/// pushes up, rather than covers.
class CortlandMessagesClearance extends StatefulWidget {
  const CortlandMessagesClearance({super.key, this.aboveKeyboard = false, required this.child});

  final bool aboveKeyboard;
  final Widget child;

  @override
  State<CortlandMessagesClearance> createState() => _CortlandMessagesClearanceState();
}

class _CortlandMessagesClearanceState extends State<CortlandMessagesClearance> {
  CortlandClearanceHost? _host;
  double? _height;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = context.findAncestorStateOfType<CortlandClearanceHost>();
    if (host != _host) {
      _host?.releaseClearance(this);
      _host = host;
      _report();
    }
  }

  @override
  void didUpdateWidget(CortlandMessagesClearance old) {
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
    if (height != null) _host?.reserveClearance(this, height, aboveKeyboard: widget.aboveKeyboard);
  }

  @override
  void dispose() {
    _host?.releaseClearance(this);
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

class _MessageBox extends StatelessWidget {
  const _MessageBox({super.key, required this.message, required this.onAction});

  final _Message message;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final radius = BorderRadius.circular(theme.metrics.controlRadius + 4);
    // Without a button it must not block what it covers.
    return IgnorePointer(
      ignoring: message.actionLabel == null,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: theme.controlBorder, width: 0.5),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 6))],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: CortlandSurface(
            color: theme.menu,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Semantics(liveRegion: true, child: Text(message.text, key: message.messageKey)),
                  if (message.actionLabel case final label?) CortlandButton(onPressed: onAction, child: Text(label)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
