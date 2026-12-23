import 'package:material_ui/material_ui.dart';

import 'brand.dart';

/// Roles Material has no name for.
class KuebikoColors extends ThemeExtension<KuebikoColors> {
  const KuebikoColors({
    required this.sidebar,
    required this.sidebarText,
    required this.sidebarActive,
    required this.accentText,
    required this.hairline,
    required this.muted,
  });

  final Color sidebar;
  final Color sidebarText;
  final Color sidebarActive;

  /// Links, locks and other accents on the page background.
  final Color accentText;
  final Color hairline;
  final Color muted;

  static const light = KuebikoColors(
    sidebar: Brand.font,
    sidebarText: Brand.background,
    sidebarActive: Brand.shadow,
    accentText: Brand.highlight,
    hairline: Color(0x3D4B3F72),
    muted: Color(0xFF55517A),
  );

  static const dark = KuebikoColors(
    sidebar: Color(0xFF12132A),
    sidebarText: Brand.background,
    sidebarActive: Brand.shadow,
    accentText: Brand.shadow2,
    hairline: Color(0x40B6ADD2),
    muted: Brand.shadow2,
  );

  static KuebikoColors of(BuildContext context) => Theme.of(context).extension<KuebikoColors>()!;

  @override
  KuebikoColors copyWith() => this;

  @override
  KuebikoColors lerp(KuebikoColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return KuebikoColors(
      sidebar: mix(sidebar, other.sidebar),
      sidebarText: mix(sidebarText, other.sidebarText),
      sidebarActive: mix(sidebarActive, other.sidebarActive),
      accentText: mix(accentText, other.accentText),
      hairline: mix(hairline, other.hairline),
      muted: mix(muted, other.muted),
    );
  }
}
