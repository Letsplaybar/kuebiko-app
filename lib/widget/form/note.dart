import 'package:material_ui/material_ui.dart';

import '../../theme/kuebiko_colors.dart';

/// A remark with an icon; [error] for things that went wrong.
class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.icon = Icons.info_outline, this.error = false});

  final String text;
  final IconData icon;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = error ? scheme.error : KuebikoColors.of(context).accentText;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: error ? scheme.error : KuebikoColors.of(context).hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.45))),
        ],
      ),
    );
  }
}
