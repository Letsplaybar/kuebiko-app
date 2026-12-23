import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../l10n.dart';

/// A text field that writes into the object behind it with [onChanged].
class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.label,
    required this.onChanged,
    this.initial = '',
    this.hint,
    this.help,
    this.secret = false,
    this.validator,
    this.keyboard,
    this.autofill,
    this.onSubmitted,
  });

  final String label;
  final String initial;
  final ValueChanged<String> onChanged;
  final String? hint;
  final String? help;

  /// Hidden, with a button to show it.
  final bool secret;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboard;
  final String? autofill;
  final VoidCallback? onSubmitted;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  late bool _hidden = widget.secret;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: widget.initial,
      obscureText: _hidden,
      autocorrect: !widget.secret,
      enableSuggestions: !widget.secret,
      keyboardType: widget.keyboard,
      inputFormatters: [if (widget.keyboard == TextInputType.number) FilteringTextInputFormatter.digitsOnly],
      autofillHints: widget.autofill == null ? null : [widget.autofill!],
      autovalidateMode: AutovalidateMode.onUnfocus,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        helperText: widget.help,
        helperMaxLines: 3,
        errorMaxLines: 3,
        suffixIcon: !widget.secret
            ? null
            : IconButton(
                tooltip: _hidden ? context.l10n.show : context.l10n.hide,
                icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
      ),
    );
  }
}
