import 'package:material_ui/material_ui.dart';

import 'page_fold.dart';
import 'page_geometry.dart';

/// Light and shade on the back of the lifted paper, which make it look round at the fold.
class PageCurl extends CustomPainter {
  const PageCurl(this.fold, this.paper);

  final PageFold fold;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = paper.computeLuminance() < .2;
    final reach = size.width * .22;
    canvas.save();
    canvas.clipPath(fold.flap);
    canvas.drawPaint(
      Paint()
        ..shader = along(
          fold.middle,
          fold.middle - fold.normal * reach,
          [
            Colors.black.withValues(alpha: .26),
            Colors.white.withValues(alpha: dark ? .10 : .42),
            Colors.black.withValues(alpha: .07),
            Colors.black.withValues(alpha: .03),
          ],
          const [0, .28, .7, 1],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PageCurl old) => old.fold != fold || old.paper != paper;
}
