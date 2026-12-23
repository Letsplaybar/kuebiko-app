import 'package:material_ui/material_ui.dart';

import '../../l10n.dart';
import '../../theme/brand.dart';

class FinishedMark extends StatelessWidget {
  const FinishedMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.finished,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          color: Brand.finished,
          shape: BoxShape.circle,
          border: Border.fromBorderSide(BorderSide(color: Brand.background, width: 2)),
        ),
        child: Padding(
          padding: EdgeInsets.all(3),
          child: Icon(Icons.check, size: 16, color: Colors.white),
        ),
      ),
    );
  }
}
