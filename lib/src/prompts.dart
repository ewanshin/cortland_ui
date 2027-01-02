import 'package:flutter/widgets.dart';

import 'button.dart';
import 'dialog.dart';
import 'text_form_field.dart';

/// Asks a question with Cancel and a confirm button, and completes with true for the confirm button and false
/// for Cancel, Esc or a tap outside. An empty [message] shows only the title. A [destructive] confirm button is
/// in the danger color; otherwise it is the default button, focused, so that Enter confirms.
Future<bool> showCortlandConfirm({
  required BuildContext context,
  required String title,
  String message = '',
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
  Key confirmKey = const Key('confirm_ok'),
  Key? dialogKey,
}) async {
  final ok = await showCortlandDialog<bool>(
    context: context,
    builder: (context) => CortlandDialog(
      key: dialogKey,
      title: Text(title),
      content: message.isEmpty ? null : Text(message),
      actions: [
        CortlandButton(onPressed: () => Navigator.pop(context, false), child: Text(cancelLabel)),
        destructive
            ? CortlandButton.destructive(
                key: confirmKey,
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmLabel),
              )
            : CortlandButton.primary(
                key: confirmKey,
                autofocus: true,
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmLabel),
              ),
      ],
    ),
  );
  return ok == true;
}

/// Asks for one line of text, and completes with it trimmed; Cancel, Esc and an empty line give null.
///
/// [validator] gets the text as typed and returns an error to show, which keeps the dialog open. The field
/// carries [fieldKey] and the confirm button [confirmKey], so that tests can find them.
Future<String?> showCortlandTextPrompt({
  required BuildContext context,
  required String title,
  String? label,
  String? initial,
  required String confirmLabel,
  required String cancelLabel,
  String? Function(String text)? validator,
  Key fieldKey = const Key('prompt_field'),
  Key confirmKey = const Key('prompt_ok'),
}) async {
  final text = await showCortlandDialog<String>(
    context: context,
    builder: (context) => _TextPrompt(
      title: title,
      label: label,
      initial: initial,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      validator: validator,
      fieldKey: fieldKey,
      confirmKey: confirmKey,
    ),
  );
  return text == null || text.isEmpty ? null : text;
}

class _TextPrompt extends StatefulWidget {
  const _TextPrompt({
    required this.title,
    required this.label,
    required this.initial,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.validator,
    required this.fieldKey,
    required this.confirmKey,
  });

  final String title;
  final String? label;
  final String? initial;
  final String confirmLabel;
  final String cancelLabel;
  final String? Function(String text)? validator;
  final Key fieldKey;
  final Key confirmKey;

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  // The dialog owns the controller, so that it outlives the closing animation.
  late final _controller = TextEditingController(text: widget.initial ?? '');
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState?.validate() ?? true) Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) => CortlandDialog(
    title: Text(widget.title),
    content: Form(
      key: _form,
      child: CortlandTextFormField(
        fieldKey: widget.fieldKey,
        controller: _controller,
        label: widget.label,
        autofocus: true,
        validator: widget.validator,
        onSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      CortlandButton(onPressed: () => Navigator.pop(context), child: Text(widget.cancelLabel)),
      CortlandButton.primary(key: widget.confirmKey, onPressed: _submit, child: Text(widget.confirmLabel)),
    ],
  );
}
