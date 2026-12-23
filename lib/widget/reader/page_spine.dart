import 'package:material_ui/material_ui.dart';

import 'page_geometry.dart';

/// The valley in the middle of an open book.
class PageSpine extends CustomPainter {
  const PageSpine({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2, reach = size.width * .05;
    final shade = Colors.black.withValues(alpha: dark ? .45 : .20);
    canvas.drawRect(
      Rect.fromLTRB(middle - reach, 0, middle + reach, size.height),
      Paint()
        ..shader = along(
          Offset(middle - reach, 0),
          Offset(middle + reach, 0),
          [Colors.transparent, shade, Colors.transparent],
          const [0, .5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(PageSpine old) => old.dark != dark;
}
