import 'package:material_ui/material_ui.dart';

class SetupSummary extends StatelessWidget {
  const SetupSummary(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: Text(label, style: text.bodySmall)),
        const SizedBox(width: 12),
        Expanded(flex: 3, child: Text(value, style: text.titleSmall)),
      ],
    );
  }
}
