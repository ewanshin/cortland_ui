import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'text_field.dart';

/// A [CortlandTextField] in a [Form]: `Form.validate()` runs [validator] on the text, and its message replaces
/// the helper in the danger color.
class CortlandTextFormField extends StatelessWidget {
  const CortlandTextFormField({
    super.key,
    this.fieldKey,
    required this.controller,
    this.label,
    this.helperText,
    this.placeholder,
    this.validator,
    this.autofocus = false,
    this.keyboardType,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.textAlign = TextAlign.start,
    this.onChanged,
    this.onSubmitted,
  });

  /// Given to the inner [CortlandTextField], so that tests can type into it.
  final Key? fieldKey;
  final TextEditingController controller;
  final String? label;
  final String? helperText;
  final String? placeholder;

  /// Gets the field's text; returns the message to show, or null when the text is fine.
  final String? Function(String text)? validator;
  final bool autofocus;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final TextAlign textAlign;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final validator = this.validator;
    return FormField<String>(
      validator: validator == null ? null : (_) => validator(controller.text),
      builder: (state) => CortlandTextField(
        key: fieldKey,
        controller: controller,
        label: label,
        helperText: helperText,
        errorText: state.errorText,
        placeholder: placeholder,
        autofocus: autofocus,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textCapitalization: textCapitalization,
        textAlign: textAlign,
        onSubmitted: onSubmitted,
        onChanged: (text) {
          state.didChange(text);
          onChanged?.call(text);
        },
      ),
    );
  }
}
