import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'kuebiko_colors.dart';

abstract final class KuebikoTheme {
  static final light = _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: Brand.highlight,
      onPrimary: Brand.background,
      secondary: Brand.shadow,
      onSecondary: Brand.background,
      secondaryContainer: Brand.shadow2,
      onSecondaryContainer: Brand.font,
      error: Color(0xFF9E2A3C),
      onError: Brand.background,
      surface: Brand.background,
      onSurface: Brand.font,
      onSurfaceVariant: Color(0xFF55517A),
      surfaceContainerLow: Color(0xFFF3F3E4),
      surfaceContainer: Color(0xFFF6F6EA),
      surfaceContainerHigh: Color(0xFFFAFAF2),
      outline: Color(0xFF8279A6),
      outlineVariant: Color(0x3D4B3F72),
      shadow: Brand.shadow,
    ),
    KuebikoColors.light,
  );

  static final dark = _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: Brand.highlight,
      onPrimary: Brand.background,
      secondary: Brand.shadow2,
      onSecondary: Brand.font,
      secondaryContainer: Brand.shadow,
      onSecondaryContainer: Brand.background,
      error: Color(0xFFF0A3AE),
      onError: Brand.font,
      surface: Color(0xFF191A36),
      onSurface: Brand.background,
      onSurfaceVariant: Brand.shadow2,
      surfaceContainerLow: Brand.font,
      surfaceContainer: Color(0xFF272850),
      surfaceContainerHigh: Color(0xFF2E2E5A),
      outline: Color(0xFF8279A6),
      outlineVariant: Color(0x40B6ADD2),
      shadow: Colors.black,
    ),
    KuebikoColors.dark,
  );

  static ThemeData _build(ColorScheme scheme, KuebikoColors colors) {
    const headline = 'Roboto Condensed';
    final base = ThemeData(colorScheme: scheme, fontFamily: 'Roboto', useMaterial3: true);
    final text = base.textTheme
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface)
        .copyWith(
          headlineLarge: TextStyle(
            fontFamily: headline,
            fontSize: 40,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
          headlineMedium: TextStyle(
            fontFamily: headline,
            fontSize: 30,
            height: 1.15,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
          titleLarge: TextStyle(
            fontFamily: headline,
            fontSize: 21,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
          titleSmall: TextStyle(fontSize: 14, height: 1.3, fontWeight: FontWeight.w500, color: scheme.onSurface),
          bodySmall: TextStyle(fontSize: 13, height: 1.35, color: colors.muted),
        );
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    const buttonPadding = EdgeInsets.symmetric(horizontal: 18, vertical: 16);
    final menu = MenuStyle(
      backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerHigh),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(10),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 6)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: colors.hairline),
        ),
      ),
    );

    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [colors],
      dividerTheme: DividerThemeData(color: colors.hairline, space: 1, thickness: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(shape: buttonShape, padding: buttonPadding),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: buttonShape,
          padding: buttonPadding,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: buttonShape, foregroundColor: colors.accentText),
      ),
      menuTheme: MenuThemeData(style: menu),
      menuButtonTheme: MenuButtonThemeData(
        style: MenuItemButton.styleFrom(
          foregroundColor: scheme.onSurface,
          iconColor: colors.muted,
          minimumSize: const Size(200, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(menuStyle: menu),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        labelStyle: TextStyle(color: colors.muted),
        floatingLabelStyle: TextStyle(color: colors.accentText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.accentText, width: 2),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Brand.background : scheme.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Brand.highlight : scheme.surfaceContainerHigh,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Brand.shadow,
        contentTextStyle: const TextStyle(fontFamily: 'Roboto', color: Brand.background),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(color: Brand.font, borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontFamily: 'Roboto', color: Brand.background, fontSize: 12),
      ),
    );
  }
}
