import 'package:material_ui/material_ui.dart';

import 'page_fold.dart';
import 'page_geometry.dart';

/// What the lifted paper darkens: the page below it and the page it lies on.
class PageShadows extends CustomPainter {
  const PageShadows(this.fold);

  final PageFold fold;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = size.width * .12;
    canvas.save();
    canvas.clipPath(fold.lifted);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = along(fold.middle, fold.middle + fold.normal * reach, [
          Colors.black.withValues(alpha: .34),
          Colors.transparent,
        ]),
    );
    canvas.restore();
    canvas.drawPath(
      fold.flap,
      Paint()
        ..color = Colors.black.withValues(alpha: .38)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * .025),
    );
  }

  @override
  bool shouldRepaint(PageShadows old) => old.fold != fold;
}
