import 'package:material_ui/material_ui.dart';

abstract final class Dimens {
  static const sidebar = 248.0;
  static const topBar = 64.0;

  /// Below this width the side menu becomes a drawer.
  static const compact = 840.0;

  static double gutter(BuildContext context) => MediaQuery.sizeOf(context).width < compact ? 16 : 32;

  static bool isCompact(BuildContext context) => MediaQuery.sizeOf(context).width < compact;
}
