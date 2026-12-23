import 'package:material_ui/material_ui.dart';

class PageClip extends CustomClipper<Path> {
  const PageClip(this.path);

  final Path path;

  @override
  Path getClip(Size size) => path;

  @override
  bool shouldReclip(PageClip old) => old.path != path;
}
