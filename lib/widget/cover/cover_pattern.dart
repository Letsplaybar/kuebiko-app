import 'package:material_ui/material_ui.dart';

import '../../theme/brand.dart';

class CoverPattern extends StatelessWidget {
  const CoverPattern({super.key, required this.seed, this.volume = 1, this.child});

  /// Ground and ink of the patterns; CoverArt takes the ink of the same pair.
  static const pairs = [
    (Brand.shadow, Brand.shadow2),
    (Brand.highlight, Brand.background),
    (Brand.font, Brand.shadow2),
    (Brand.shadow2, Brand.font),
    (Brand.background, Brand.highlight),
    (Brand.shadow, Brand.background),
  ];

  final int seed;
  final int volume;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final (ground, ink) = pairs[seed % pairs.length];
    return CustomPaint(
      painter: _Pattern(seed: seed, volume: volume, ground: ground, ink: ink),
      child: child,
    );
  }
}

class _Pattern extends CustomPainter {
  const _Pattern({required this.seed, required this.volume, required this.ground, required this.ink});

  final int seed;
  final int volume;
  final Color ground;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);
    final fill = Paint()..color = ink.withValues(alpha: .34);
    final line = Paint()
      ..color = ink.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .02;
    final shift = volume * .07;
    switch (seed % 4) {
      case 0: // rising circles
        for (var i = 0; i < 5; i++) {
          final center = Offset(w * (.2 + shift + i * .12), h * (.98 - i * .07));
          canvas.drawCircle(center, w * (.5 - i * .08), i.isEven ? fill : line);
        }
      case 1: // hills
        for (var i = 0; i < 3; i++) {
          final top = h * (.6 + i * .13);
          final path = Path()
            ..moveTo(0, top + h * .06)
            ..quadraticBezierTo(w * (.25 + shift), top - h * .14, w * .6, top + h * .04)
            ..quadraticBezierTo(w * .85, top + h * .12, w, top - h * .03)
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close();
          canvas.drawPath(path, fill);
        }
        canvas.drawCircle(Offset(w * (.72 - shift * .6), h * .5), w * .11, line);
      case 2: // stripes
        for (var i = 0; i < 7; i++) {
          final x = w * (i * .22 - .3 + shift);
          final path = Path()
            ..moveTo(x, h)
            ..lineTo(x + w * .5, h * .5)
            ..lineTo(x + w * .6, h * .5)
            ..lineTo(x + w * .1, h)
            ..close();
          canvas.drawPath(path, fill);
        }
      default: // windows
        for (var row = 0; row < 4; row++) {
          for (var column = 0; column < 4; column++) {
            final box = Rect.fromLTWH(w * (.09 + column * .215), h * (.52 + row * .115), w * .17, h * .085);
            canvas.drawRect(box, (row * 4 + column + volume) % 3 == 0 ? fill : line);
          }
        }
    }
  }

  @override
  bool shouldRepaint(_Pattern old) =>
      old.seed != seed || old.volume != volume || old.ground != ground || old.ink != ink;
}
