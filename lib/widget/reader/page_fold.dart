import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// The geometry of a leaf whose corner is pulled over. The fold is the line in the middle between
/// the corner and where it is now; the part beyond it lies mirrored on the rest.
class PageFold {
  PageFold(this.size, double progress, {bool fromTop = false}) {
    final w = size.width, h = size.height;
    final t = progress.clamp(.0001, 1.0);
    final corner = Offset(w, fromTop ? 0 : h);
    // the corner moves on a flat arc around the spine, so the paper never tears off there
    final lift = w * .28 * sin(pi * t) * (fromTop ? 1 : -1);
    final pulled = Offset(w * cos(pi * t), corner.dy + lift);

    middle = (corner + pulled) / 2;
    final way = corner - pulled;
    normal = way / way.distance;

    final page = [Offset.zero, Offset(w, 0), Offset(w, h), Offset(0, h)];
    flat = _path(_cut(page, keepLifted: false));
    final liftedPoints = _cut(page, keepLifted: true);
    lifted = _path(liftedPoints);
    flap = _path([for (final point in liftedPoints) reflect(point)]);

    // p - 2 ((p - m) n) n
    final nx = normal.dx, ny = normal.dy;
    final d = middle.dx * nx + middle.dy * ny;
    mirror = Matrix4.identity()
      ..setEntry(0, 0, 1 - 2 * nx * nx)
      ..setEntry(0, 1, -2 * nx * ny)
      ..setEntry(1, 0, -2 * nx * ny)
      ..setEntry(1, 1, 1 - 2 * ny * ny)
      ..setEntry(0, 3, 2 * d * nx)
      ..setEntry(1, 3, 2 * d * ny);
  }

  final Size size;

  /// A point of the fold and the direction towards the pulled corner.
  late final Offset middle;
  late final Offset normal;

  /// What still lies flat, what is lifted, and where the lifted part is now.
  late final Path flat;
  late final Path lifted;
  late final Path flap;
  late final Matrix4 mirror;

  double _side(Offset p) => (p.dx - middle.dx) * normal.dx + (p.dy - middle.dy) * normal.dy;

  Offset reflect(Offset p) => p - normal * (2 * _side(p));

  List<Offset> _cut(List<Offset> polygon, {required bool keepLifted}) {
    double inside(Offset p) => keepLifted ? _side(p) : -_side(p);
    final result = <Offset>[];
    for (var i = 0; i < polygon.length; i++) {
      final a = polygon[i], b = polygon[(i + 1) % polygon.length];
      final da = inside(a), db = inside(b);
      if (da >= 0) result.add(a);
      if ((da > 0 && db < 0) || (da < 0 && db > 0)) result.add(a + (b - a) * (da / (da - db)));
    }
    return result;
  }

  static Path _path(List<Offset> points) => points.length < 3 ? Path() : (Path()..addPolygon(points, true));
}
