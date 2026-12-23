import 'package:material_ui/material_ui.dart';

/// The five colours the project was given. Every other colour is derived from them.
abstract final class Brand {
  static const background = Color(0xFFEBEBD3);
  static const font = Color(0xFF1F2041);
  static const shadow = Color(0xFF4B3F72);
  static const shadow2 = Color(0xFFB6ADD2);
  static const highlight = Color(0xFF19647E);

  /// Only for "finished": the one colour outside the scheme.
  static const finished = Color(0xFF2F8F5B);
}
