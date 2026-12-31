import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'surface.dart';
import 'theme.dart';

/// Shows a [CortlandDialog], or another widget, in the middle of the window.
///
/// Completes with the value given to [Navigator.pop]. Esc closes it with null, unless [dismissible] is false.
/// A click outside does not close it, as on the Mac.
Future<T?> showCortlandDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
}) => _show(context, builder, dismissible, Alignment.center, const Offset(0, 0));

/// Shows a [CortlandSheet], or another widget, that slides in at the top of the window.
///
/// Completes and closes like [showCortlandDialog].
Future<T?> showCortlandSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
}) => _show(context, builder, dismissible, Alignment.topCenter, const Offset(0, -0.08));

Future<T?> _show<T>(
  BuildContext context,
  WidgetBuilder builder,
  bool dismissible,
  Alignment alignment,
  Offset slideFrom,
) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  return navigator.push<T>(
    RawDialogRoute<T>(
      barrierDismissible: false,
      barrierColor: const Color(0x33000000),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, _, _) => PopScope(
        canPop: dismissible,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () {
              // Asks, because the content can have a PopScope of its own.
              Navigator.of(context).maybePop();
            },
          },
          // A scope of its own, so that Esc works before anything inside has the focus.
          child: FocusScope(
            autofocus: true,
            child: themes.wrap(
              Padding(
                padding: MediaQuery.viewInsetsOf(context),
                child: SafeArea(
                  minimum: const EdgeInsets.all(20),
                  child: Align(
                    alignment: alignment,
                    child: Builder(builder: builder),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(begin: slideFrom, end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

/// A short question or message with buttons. Show it with [showCortlandDialog].
class CortlandDialog extends StatelessWidget {
  const CortlandDialog({super.key, required this.title, this.content, this.width = 340, required this.actions});

  final Widget title;
  final Widget? content;
  final double width;

  /// Buttons, with the main one last. Give that one `autofocus` to let Enter press it.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      width: width,
      actions: actions,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Title(title),
          if (content != null) ...[const SizedBox(height: 6), content!],
        ],
      ),
    );
  }
}

/// A larger panel for settings and forms. Show it with [showCortlandSheet].
class CortlandSheet extends StatelessWidget {
  const CortlandSheet({super.key, this.title, this.width = 520, required this.actions, required this.child});

  final Widget? title;
  final double width;

  /// Buttons, with the main one last.
  final List<Widget> actions;

  /// Scrolls when it is taller than the window.
  final Widget child;

  @override
  Widget build(BuildContext context) => _Panel(title: title, width: width, actions: actions, child: child);
}

class _Title extends StatelessWidget {
  const _Title(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    namesRoute: true,
    header: true,
    child: DefaultTextStyle(style: CortlandTheme.of(context).heading, child: child),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({this.title, required this.width, required this.actions, required this.child});

  final Widget? title;
  final double width;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final radius = BorderRadius.circular(theme.metrics.controlRadius + 6);
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: Container(
        constraints: BoxConstraints(maxWidth: width),
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: theme.controlBorder, width: 0.5),
          boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 30, offset: Offset(0, 10))],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: CortlandSurface(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final line = MediaQuery.textScalerOf(context).scale(theme.metrics.fontSize) * 1.3;
                // With large text and an open keyboard the buttons alone could fill the window.
                final isTight = constraints.maxHeight < line * 7;
                final buttons = Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The title scrolls too: a phone with its keyboard open has little room. Half of the space stays.
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 16,
                            children: [
                              if (title != null) _Title(title!),
                              child,
                              if (isTight && actions.isNotEmpty) buttons,
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!isTight && actions.isNotEmpty)
                      Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), child: buttons),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
