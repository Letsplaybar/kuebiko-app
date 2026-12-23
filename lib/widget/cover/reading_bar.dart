import 'package:material_ui/material_ui.dart';

import '../../l10n.dart';
import '../../theme/brand.dart';

class ReadingBar extends StatelessWidget {
  const ReadingBar({super.key, required this.value, this.height = 5, this.track = Brand.background});

  final double value;
  final double height;
  final Color track;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.percentRead((value * 100).round()),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: ColoredBox(
          color: track,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value,
            child: const ColoredBox(color: Brand.highlight),
          ),
        ),
      ),
    );
  }
}
