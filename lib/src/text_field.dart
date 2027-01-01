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
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints = const [],
    this.autocorrect,
    this.minLines,
    this.maxLines = 1,
    this.contextMenuBuilder,
    this.prefix,
    this.suffix,
    this.inputFormatters,
    this.textAlign = TextAlign.start,
    this.style,
    this.readOnly = false,
    this.onTap,
    this.invalid = false,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// The name of the field, shown above it.
  final String? label;
  final String? placeholder;

  /// Shown below the field, unless there is an [errorText].
  final String? helperText;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscureText;
  final bool enabled;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String> autofillHints;

  /// Whether the system may correct and suggest words. Defaults to true, and to false for hidden text.
  /// Set it to false for a password that is shown.
  final bool? autocorrect;
  final int? minLines;

  /// With null the field grows with its text.
  final int? maxLines;

  /// Defaults to the menu of the platform.
  final EditableTextContextMenuBuilder? contextMenuBuilder;
  final Widget? prefix;
  final Widget? suffix;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;

  /// Merged over the theme's body text, such as for a larger amount.
  final TextStyle? style;
  final bool readOnly;
  final GestureTapCallback? onTap;

  /// Draws the border in the danger color, for a value the app rejected. With [errorText] it always is.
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
    final corrects = widget.autocorrect ?? !widget.obscureText;
    final hasError = widget.invalid || widget.errorText != null;
    final field = Opacity(
      opacity: widget.enabled ? 1 : 0.5,
      child: ListenableBuilder(
        listenable: _node,
        builder: (context, child) => FocusRing(
          visible: _node.hasFocus,
          color: hasError ? theme.danger : theme.accent,
          radius: radius,
          child: child!,
        ),
        child: DefaultSelectionStyle(
          cursorColor: theme.accent,
          selectionColor: theme.accent.withValues(alpha: 0.3),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: metrics.controlHeight),
            // The prefix and suffix stay outside of the inner field, so that screen readers find their buttons.
            // A click on them must not take the focus.
            child: TextFieldTapRegion(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.light ? theme.content : theme.window,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(color: hasError ? theme.danger : theme.controlBorder),
                ),
                child: Row(
                  children: [
                    ?widget.prefix,
                    Expanded(
                      child: MergeSemantics(
                        child: Semantics(
                          label: widget.label,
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
                              autocorrect: corrects,
                              enableSuggestions: corrects,
                              minLines: widget.minLines,
                              maxLines: widget.maxLines,
                              inputFormatters: widget.inputFormatters,
                              textAlign: widget.textAlign,
                              readOnly: widget.readOnly,
                              onTap: widget.onTap,
                              textCapitalization: widget.textCapitalization,
                              contextMenuBuilder: widget.contextMenuBuilder ?? _platformMenu,
                              enabled: widget.enabled,
                              autofocus: widget.autofocus,
                              keyboardType: widget.keyboardType,
                              textInputAction: widget.textInputAction,
                              autofillHints: widget.autofillHints,
                              keyboardAppearance: theme.brightness,
                              cursorColor: theme.accent,
                              cursorWidth: 1.5,
                              padding: EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: (metrics.controlHeight - metrics.fontSize * 1.3) / 2,
                              ),
                              decoration: const BoxDecoration(),
                            ),
                          ),
                        ),
                      ),
                    ),
                    ?widget.suffix,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final below = widget.errorText ?? widget.helperText;
    if (widget.label == null && below == null) return field;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label case final label?)
          ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.enabled ? _node.requestFocus : null,
              child: Padding(
                padding: const EdgeInsets.only(left: 2, bottom: 4),
                child: Text(label, style: theme.small.copyWith(fontWeight: FontWeight.w500)),
              ),
            ),
          ),
        field,
        if (below != null)
          Padding(
            padding: const EdgeInsets.only(left: 2, top: 4),
            child: Semantics(
              liveRegion: widget.errorText != null,
              child: Text(
                below,
                style: widget.errorText != null ? theme.small.copyWith(color: theme.danger) : theme.small,
              ),
            ),
          ),
      ],
    );
  }

  static Widget _platformMenu(BuildContext context, EditableTextState state) =>
      CupertinoAdaptiveTextSelectionToolbar.editableText(editableTextState: state);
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
                    container: true,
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
