import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'mf_colors.dart';

/// Corner radii from MediaFlo: buttons and fields 8, menus 9, cards 14, pills fully round.
class MfRadius {
  static const small = 6.0;
  static const control = 8.0;
  static const menu = 9.0;
  static const card = 14.0;
}

/// [fontFallback] names fonts to try for characters the platform font lacks; the screenshot renderer uses it.
ThemeData buildMfTheme(MfColors c, {List<String>? fontFallback}) {
  final text = Typography.material2021(platform: defaultTargetPlatform).black.apply(
        bodyColor: c.text,
        displayColor: c.text,
        fontFamilyFallback: fontFallback,
      );
  final scheme = ColorScheme(
    brightness: c.dark ? Brightness.dark : Brightness.light,
    primary: c.accent,
    onPrimary: c.accentText,
    secondary: c.accent,
    onSecondary: c.accentText,
    error: MfColors.bad,
    onError: Colors.white,
    surface: c.window,
    onSurface: c.text,
    surfaceContainerHighest: c.raised,
    outline: c.border,
    outlineVariant: c.line,
  );
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(MfRadius.control),
    borderSide: BorderSide(color: c.line),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.window,
    canvasColor: c.window,
    dividerColor: c.border,
    splashFactory: NoSplash.splashFactory,
    highlightColor: c.hover,
    extensions: [c],
    appBarTheme: AppBarTheme(
      backgroundColor: c.window,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: text.titleLarge!.copyWith(color: c.text, fontSize: 18, fontWeight: FontWeight.w700),
    ),
    textTheme: text,
    fontFamilyFallback: fontFallback,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.field,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(borderSide: BorderSide(color: c.accent)),
      errorBorder: outline.copyWith(borderSide: const BorderSide(color: MfColors.bad)),
      focusedErrorBorder: outline.copyWith(borderSide: const BorderSide(color: MfColors.bad)),
      labelStyle: TextStyle(color: c.muted),
      hintStyle: TextStyle(color: c.muted),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.field,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: c.dark ? 0.18 : 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MfRadius.menu),
        side: BorderSide(color: c.border),
      ),
      textStyle: TextStyle(color: c.text, fontSize: 14),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.panel,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MfRadius.card),
        side: BorderSide(color: c.border),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.panel,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(MfRadius.card)),
        side: BorderSide(color: c.border),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.raised,
      contentTextStyle: TextStyle(color: c.text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MfRadius.control),
        side: BorderSide(color: c.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.border, space: 1, thickness: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.accent,
      linearTrackColor: c.border,
      linearMinHeight: 6,
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      side: BorderSide(color: c.border, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent : Colors.transparent),
      checkColor: WidgetStatePropertyAll(c.accentText),
    ),
  );
}
