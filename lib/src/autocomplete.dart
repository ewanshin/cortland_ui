import 'package:flutter/widgets.dart';

import 'text_field.dart';
import 'theme.dart';

/// A text field that suggests matching items in a list below it while the user types.
/// Arrow keys move through the list, Enter picks, Esc closes it.
class CortlandAutocomplete<T extends Object> extends StatefulWidget {
  const CortlandAutocomplete({
    super.key,
    required this.optionsBuilder,
    required this.onSelected,
    this.displayStringForOption = RawAutocomplete.defaultStringForOption,
    this.optionBuilder,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.invalid = false,
    this.maxOptionsHeight = 240,
  });

  /// The suggestions for the text typed so far. Empty hides the list.
  final AutocompleteOptionsBuilder<T> optionsBuilder;
  final AutocompleteOnSelected<T>? onSelected;

  /// The text put in the field when an option is picked, and shown in the list.
  final AutocompleteOptionToString<T> displayStringForOption;

  /// Builds a row of the list. Defaults to the option's text.
  final Widget Function(BuildContext context, T option)? optionBuilder;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? placeholder;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool invalid;
  final double maxOptionsHeight;

  @override
  State<CortlandAutocomplete<T>> createState() => _CortlandAutocompleteState<T>();
}

class _CortlandAutocompleteState<T extends Object> extends State<CortlandAutocomplete<T>> {
  // RawAutocomplete takes a controller only together with a focus node.
  TextEditingController? _ownController;
  FocusNode? _ownNode;

  TextEditingController get _controller => widget.controller ?? (_ownController ??= TextEditingController());
  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());

  @override
  void dispose() {
    _ownController?.dispose();
    _ownNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawAutocomplete<T>(
    textEditingController: _controller,
    focusNode: _node,
    optionsBuilder: widget.optionsBuilder,
    displayStringForOption: widget.displayStringForOption,
    onSelected: widget.onSelected,
    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) => CortlandTextField(
      controller: controller,
      focusNode: focusNode,
      placeholder: widget.placeholder,
      enabled: widget.enabled,
      invalid: widget.invalid,
      onChanged: widget.onChanged,
      onSubmitted: (value) {
        onFieldSubmitted();
        widget.onSubmitted?.call(value);
      },
    ),
    optionsViewBuilder: (context, onSelected, options) => _Options<T>(
      options: options,
      onSelected: onSelected,
      maxHeight: widget.maxOptionsHeight,
      builder: widget.optionBuilder ?? (context, option) => Text(widget.displayStringForOption(option)),
    ),
  );
}

class _Options<T extends Object> extends StatelessWidget {
  const _Options({required this.options, required this.onSelected, required this.maxHeight, required this.builder});

  final Iterable<T> options;
  final AutocompleteOnSelected<T> onSelected;
  final double maxHeight;
  final Widget Function(BuildContext context, T option) builder;

  @override
  Widget build(BuildContext context) {
    final theme = CortlandTheme.of(context);
    final highlighted = AutocompleteHighlightedOption.of(context);
    final list = options.toList();
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.menu,
              borderRadius: BorderRadius.circular(theme.metrics.controlRadius + 3),
              border: Border.all(color: theme.controlBorder, width: 0.5),
              boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 6))],
            ),
            child: ListView.builder(
              padding: const EdgeInsets.all(5),
              shrinkWrap: true,
              itemCount: list.length,
              itemBuilder: (context, index) {
                final option = list[index];
                final active = index == highlighted;
                if (active) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted) Scrollable.ensureVisible(context, alignment: 0.5);
                  });
                }
                return Semantics(
                  button: true,
                  selected: active,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelected(option),
                    child: Container(
                      constraints: BoxConstraints(minHeight: theme.metrics.rowHeight - 4),
                      alignment: AlignmentDirectional.centerStart,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: active ? theme.accent : null,
                        borderRadius: BorderRadius.circular(theme.metrics.controlRadius),
                      ),
                      child: DefaultTextStyle(
                        style: theme.body.copyWith(color: active ? theme.onAccent : theme.text),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        child: builder(context, option),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
