import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';

class SetupCommand extends StatelessWidget {
  const SetupCommand(this.label, this.command);

  final String label;
  final String command;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Brand.font, borderRadius: BorderRadius.circular(8)),
          child: SelectableText(
            command,
            style: const TextStyle(
              fontFamily: 'Consolas',
              fontFamilyFallback: ['Menlo', 'monospace', 'Roboto'],
              color: Brand.background,
            ),
          ),
        ),
      ],
    );
  }
}
