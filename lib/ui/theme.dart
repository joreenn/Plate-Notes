import 'package:flutter/material.dart';

abstract final class InkColors {
  static const paper = Color(0xfffaf6ed);
  static const sheet = Color(0xfffffcf6);
  static const hero = Color(0xfff4e8d6);
  static const ink = Color(0xff29231d);
  static const muted = Color(0xff675b4e);
  static const line = Color(0xffe5d8c7);
  static const rust = Color(0xff97412b);
  static const blush = Color(0xfff3dfd2);
  static const olive = Color(0xff3f553a);
  static const oliveWash = Color(0xffe9eddf);
}

TextStyle editorial(double size) => TextStyle(
  fontFamily: 'Instrument Serif',
  fontSize: size,
  height: 1.02,
  color: InkColors.ink,
);

ThemeData plateTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: InkColors.rust).copyWith(
    primary: InkColors.rust,
    onPrimary: Colors.white,
    primaryContainer: InkColors.blush,
    onPrimaryContainer: InkColors.rust,
    surface: InkColors.sheet,
    onSurface: InkColors.ink,
    onSurfaceVariant: InkColors.muted,
    outline: InkColors.muted,
    outlineVariant: InkColors.line,
  );
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: InkColors.line),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: InkColors.paper,
    fontFamily: 'DM Sans',
    visualDensity: VisualDensity.standard,
    dividerColor: InkColors.line,
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: InkColors.sheet,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: InkColors.rust, width: 1.5),
      ),
      prefixIconColor: InkColors.rust,
      floatingLabelStyle: const TextStyle(color: InkColors.rust),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: InkColors.paper,
      foregroundColor: InkColors.ink,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        side: const BorderSide(color: InkColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: InkColors.sheet,
      selectedColor: InkColors.blush,
      side: const BorderSide(color: InkColors.line),
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
  );
}
