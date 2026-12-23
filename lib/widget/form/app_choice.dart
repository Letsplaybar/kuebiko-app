import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_field.dart';

/// A choice from a list, looking like [AppField].
class AppChoice<T> extends StatelessWidget {
  const AppChoice({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.help,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final String? help;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label, helperText: help, helperMaxLines: 3),
    items: [for (final MapEntry(:key, :value) in options.entries) DropdownMenuItem(value: key, child: Text(value))],
    onChanged: (value) => onChanged(value as T),
  );
}
