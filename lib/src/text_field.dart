import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import 'glyphs.dart';
import 'pressable.dart';
import 'theme.dart';

/// A text field, one line unless [maxLines] says otherwise. Editing, input methods and selection come from
/// [CupertinoTextField].
class CortlandTextField extends StatefulWidget {
  const CortlandTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints = const [],
    this.prefix,
    this.suffix,
    this.inputFormatters,
    this.maxLines = 1,
    this.minLines,
    this.textAlign = TextAlign.start,
    this.style,
    this.readOnly = false,
    this.onTap,
    this.invalid = false,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? placeholder;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscureText;
  final bool enabled;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String> autofillHints;
  final Widget? prefix;
  final Widget? suffix;
  final List<TextInputFormatter>? inputFormatters;

  /// Null lets the field grow with its text.
  final int? maxLines;
  final int? minLines;
  final TextAlign textAlign;

  /// Merged over the theme's body text, such as for a larger amount.
  final TextStyle? style;
  final bool readOnly;
  final GestureTapCallback? onTap;

  /// Draws the border in the danger color, for a value the app rejected. The app shows why.
  final bool invalid;
  final TextCapitalization textCapitalization;

  @override
  State<CortlandTextField> createState() => _CortlandTextFieldState();
}

class _CortlandTextFieldState extends State<CortlandTextField> {
  FocusNode? _ownNode;
  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());

  @override
  void dispose() {
    _ownNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final metrics = theme.metrics;
    final radius = metrics.controlRadius;
    return Opacity(
      opacity: widget.enabled ? 1 : 0.5,
      child: ListenableBuilder(
        listenable: _node,
        builder: (context, child) =>
            FocusRing(visible: _node.hasFocus, color: theme.accent, radius: radius, child: child!),
        child: DefaultSelectionStyle(
          cursorColor: theme.accent,
          selectionColor: theme.accent.withValues(alpha: 0.3),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: metrics.controlHeight),
            child: CupertinoTextField(
              controller: widget.controller,
              focusNode: _node,
              placeholder: widget.placeholder,
              placeholderStyle: theme.body.copyWith(color: theme.secondaryText),
              style: theme.body.merge(widget.style),
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              obscureText: widget.obscureText,
              autocorrect: !widget.obscureText,
              enableSuggestions: !widget.obscureText,
              enabled: widget.enabled,
              autofocus: widget.autofocus,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              autofillHints: widget.autofillHints,
              keyboardAppearance: theme.brightness,
              cursorColor: theme.accent,
              cursorWidth: 1.5,
              prefix: widget.prefix,
              suffix: widget.suffix,
              inputFormatters: widget.inputFormatters,
              maxLines: widget.maxLines,
              minLines: widget.minLines,
              textAlign: widget.textAlign,
              readOnly: widget.readOnly,
              onTap: widget.onTap,
              textCapitalization: widget.textCapitalization,
              padding: EdgeInsets.symmetric(
                horizontal: 8,
                vertical: (metrics.controlHeight - metrics.fontSize * 1.3) / 2 - 1,
              ),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.light ? theme.content : theme.window,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: widget.invalid ? theme.danger : theme.controlBorder),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A search field with a clear button. Esc clears it too.
class CortlandSearchField extends StatefulWidget {
  const CortlandSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.onChanged,
    this.autofocus = false,
    required this.clearLabel,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? placeholder;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  /// What screen readers call the clear button.
  final String clearLabel;

  @override
  State<CortlandSearchField> createState() => _CortlandSearchFieldState();
}

class _CortlandSearchFieldState extends State<CortlandSearchField> {
  TextEditingController? _ownController;
  TextEditingController get _controller => widget.controller ?? (_ownController ??= TextEditingController());

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final glyphSize = theme.metrics.fontSize - 1;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final empty = _controller.text.isEmpty;
        return CallbackShortcuts(
          bindings: {if (!empty) const SingleActivator(LogicalKeyboardKey.escape): _clear},
          child: CortlandTextField(
            controller: _controller,
            focusNode: widget.focusNode,
            placeholder: widget.placeholder,
            onChanged: widget.onChanged,
            autofocus: widget.autofocus,
            textInputAction: TextInputAction.search,
            prefix: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: GlyphIcon(Glyph.search, color: theme.secondaryText, size: glyphSize),
            ),
            suffix: empty
                ? null
                : Semantics(
                    button: true,
                    label: widget.clearLabel,
                    onTap: _clear,
                    child: GestureDetector(
                      excludeFromSemantics: true,
                      behavior: HitTestBehavior.opaque,
                      onTap: _clear,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: GlyphIcon(Glyph.clear, color: theme.secondaryText, size: glyphSize - 2),
                      ),
                    ),
                  ),
          ),
        );
      },
    );
  }
}
