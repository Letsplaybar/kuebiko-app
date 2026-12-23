import 'package:material_ui/material_ui.dart';

import 'field_column.dart';

class FieldPair extends StatelessWidget {
  const FieldPair(this.first, this.second, {super.key, this.flex = const (1, 1)});

  final Widget first;
  final Widget second;
  final (int, int) flex;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => box.maxWidth < 420
        ? FieldColumn(children: [first, second])
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: flex.$1, child: first),
              const SizedBox(width: 12),
              Expanded(flex: flex.$2, child: second),
            ],
          ),
  );
}
