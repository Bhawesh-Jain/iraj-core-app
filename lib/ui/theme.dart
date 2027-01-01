import 'package:flutter/material.dart';

import 'tokens.dart';

/// Outfit for text and Montserrat for the brand, as on the website, with
/// Noto Sans Devanagari for Hindi. All three are bundled in assets/fonts.
const sans = 'Outfit';
const brandFont = 'Montserrat';
const _fallback = ['NotoSansDevanagari'];

ThemeData irajTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? Iraj.dark : Iraj.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.accent,
    onPrimaryContainer: c.accentForeground,
    secondary: c.foreground,
    onSecondary: c.card,
    secondaryContainer: c.muted,
    onSecondaryContainer: c.foreground,
    tertiary: c.info,
    onTertiary: Colors.white,
    error: c.destructive,
    onError: Colors.white,
    surface: c.card,
    onSurface: c.foreground,
    onSurfaceVariant: c.mutedForeground,
    surfaceContainerLowest: c.card,
    surfaceContainerLow: c.card,
    surfaceContainer: c.card,
    surfaceContainerHigh: c.card,
    surfaceContainerHighest: c.muted,
    outline: c.border,
    outlineVariant: c.border,
    shadow: const Color(0xFF101828),
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: sans,
    fontFamilyFallback: _fallback,
  );
  TextStyle? s(TextStyle? style, {FontWeight? w, double? size, double? h}) =>
      style?.copyWith(
        color: c.foreground,
        fontWeight: w,
        fontSize: size,
        height: h,
        letterSpacing: 0,
      );
  final text = base.textTheme;
  final textTheme = text.copyWith(
    headlineLarge: s(text.headlineLarge, w: FontWeight.w700, size: 30),
    headlineMedium: s(text.headlineMedium, w: FontWeight.w700, size: 26),
    headlineSmall: s(text.headlineSmall, w: FontWeight.w600, size: 22),
    titleLarge: s(text.titleLarge, w: FontWeight.w600, size: 19),
    titleMedium: s(text.titleMedium, w: FontWeight.w600, size: 16),
    titleSmall: s(text.titleSmall, w: FontWeight.w600, size: 14),
    bodyLarge: s(text.bodyLarge, size: 16, h: 1.4),
    bodyMedium: s(text.bodyMedium, size: 14, h: 1.4),
    bodySmall: text.bodySmall
        ?.copyWith(color: c.mutedForeground, fontSize: 12.5, letterSpacing: 0),
    labelLarge: s(text.labelLarge, w: FontWeight.w600, size: 15),
    labelMedium: text.labelMedium?.copyWith(
        color: c.mutedForeground,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 0),
    labelSmall: text.labelSmall?.copyWith(
        color: c.mutedForeground,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6),
  );

  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Radii.md),
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 18, vertical: 14);
  const buttonText = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: _fallback,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  return base.copyWith(
    extensions: [c],
    scaffoldBackgroundColor: c.background,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: c.foreground,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: c.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
        side: BorderSide(color: c.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      iconColor: c.mutedForeground,
      titleTextStyle: textTheme.titleSmall,
      subtitleTextStyle: textTheme.bodySmall,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      shape: rounded,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        disabledBackgroundColor: c.muted,
        disabledForegroundColor: c.mutedForeground,
        padding: buttonPadding,
        textStyle: buttonText,
        shape: rounded,
        elevation: 0,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        padding: buttonPadding,
        textStyle: buttonText,
        shape: rounded,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.foreground,
        backgroundColor: c.card,
        side: BorderSide(color: c.border),
        padding: buttonPadding,
        textStyle: buttonText,
        shape: rounded,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.accentForeground,
        textStyle: buttonText.copyWith(fontSize: 14),
        shape: rounded,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: c.foreground),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: TextStyle(color: c.mutedForeground),
      hintStyle: TextStyle(color: c.mutedForeground),
      prefixIconColor: c.mutedForeground,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide(color: c.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide(color: c.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide(color: c.primary, width: 1.6),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.muted,
      side: BorderSide.none,
      labelStyle: textTheme.labelMedium?.copyWith(color: c.foreground),
      shape: const StadiumBorder(),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: c.accent,
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: sans,
          fontFamilyFallback: _fallback,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? c.foreground
              : c.mutedForeground,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? c.accentForeground
              : c.mutedForeground,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: const TextStyle(
        fontFamily: sans,
        fontFamilyFallback: _fallback,
        color: Colors.white,
        fontSize: 14,
      ),
      shape: rounded,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.xl)),
      titleTextStyle: textTheme.titleLarge,
      contentTextStyle: textTheme.bodyMedium,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.card,
      surfaceTintColor: Colors.transparent,
      shape: rounded,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.muted,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? c.primary : null),
      checkColor: WidgetStatePropertyAll(c.onPrimary),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? c.primary : null),
    ),
  );
}
