import 'dart:async';

import 'package:flutter/widgets.dart';

import 'button.dart';
import 'surface.dart';
import 'theme.dart';

/// Shows short messages at the bottom of [child].
///
/// Put it once around the app's navigator, for example in the `builder` of the app widget, so that messages show
/// above dialogs too. Then call `CortlandMessages.of(context).show('Saved')`.
class CortlandMessages extends StatefulWidget {
  const CortlandMessages({super.key, required this.child});

  final Widget child;

  static CortlandMessagesState of(BuildContext context) => context.findAncestorStateOfType<CortlandMessagesState>()!;

  @override
  State<CortlandMessages> createState() => CortlandMessagesState();
}

typedef _Message = ({String text, Duration duration, String? actionLabel, VoidCallback? onAction});

class CortlandMessagesState extends State<CortlandMessages> {
  _Message? _message;
  Timer? _timer;

  /// Comes after the one that is shown.
  _Message? _next;

  /// Shows [text] for a while. It takes the place of a message that is still there, or with [waits] comes after it.
  void show(
    String text, {
    Duration duration = const Duration(seconds: 3),
    String? actionLabel,
    VoidCallback? onAction,
    bool waits = false,
  }) {
    final message = (text: text, duration: duration, actionLabel: actionLabel, onAction: onAction);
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
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      Positioned.fill(
        child: Padding(
          padding: MediaQuery.viewInsetsOf(context),
          child: SafeArea(
            minimum: const EdgeInsets.all(20),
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
      ),
    ],
  );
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
                  Semantics(liveRegion: true, child: Text(message.text)),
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
