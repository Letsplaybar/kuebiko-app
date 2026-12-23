import 'package:material_ui/material_ui.dart';

Shader along(Offset from, Offset to, List<Color> colors, [List<double>? stops]) {
  // an alignment gradient needs a box; this one runs exactly between two points
  final box = Rect.fromPoints(from, to).inflate(1);
  Alignment at(Offset p) =>
      Alignment((p.dx - box.center.dx) / (box.width / 2), (p.dy - box.center.dy) / (box.height / 2));
  return LinearGradient(begin: at(from), end: at(to), colors: colors, stops: stops).createShader(box);
}
