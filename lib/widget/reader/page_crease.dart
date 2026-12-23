import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'page_geometry.dart';

/// The inner edge of a picture that is bound into a book.
class PageCrease extends CustomPainter {
  const PageCrease({required this.atRight});

  final bool atRight;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = size.width * .06;
    final edge = atRight ? size.width : 0.0;
    final inside = atRight ? edge - reach : reach;
    canvas.drawRect(
      Rect.fromLTRB(min(edge, inside), 0, max(edge, inside), size.height),
      Paint()
        ..shader = along(Offset(edge, 0), Offset(inside, 0), [
          Colors.black.withValues(alpha: .22),
          Colors.transparent,
        ]),
    );
  }

  @override
  bool shouldRepaint(PageCrease old) => old.atRight != atRight;
}
