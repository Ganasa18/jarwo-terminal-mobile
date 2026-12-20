import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart' show TerminalTheme;

TerminalTheme ansiTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return TerminalTheme(
    cursor: const Color(0xff899cac),
    selection: const Color(0x55899cac),
    foreground: Color(dark ? 0xffd6d6de : 0xff23232b),
    background: Color(dark ? 0xff08080a : 0xfffbfbfc),
    black: const Color(0xff23232b),
    white: const Color(0xffd6d6de),
    red: Color(dark ? 0xffef8282 : 0xffb52b39),
    green: Color(dark ? 0xff79cca4 : 0xff23754f),
    yellow: Color(dark ? 0xffd9ba6d : 0xff805c0d),
    blue: Color(dark ? 0xff7fb7e0 : 0xff316d9d),
    magenta: Color(dark ? 0xffc497d8 : 0xff85519b),
    cyan: Color(dark ? 0xff7fcacb : 0xff267879),
    brightBlack: const Color(0xff7c7c88),
    brightRed: Color(dark ? 0xffffa0a0 : 0xffb52b39),
    brightGreen: Color(dark ? 0xff9ee3bc : 0xff23754f),
    brightYellow: Color(dark ? 0xfff0d890 : 0xff805c0d),
    brightBlue: Color(dark ? 0xff9bcced : 0xff316d9d),
    brightMagenta: Color(dark ? 0xffdcb5ec : 0xff85519b),
    brightCyan: Color(dark ? 0xffa5e4e3 : 0xff267879),
    brightWhite: Color(dark ? 0xfff4f4f7 : 0xff23232b),
    searchHitBackground: const Color(0xffd9ba6d),
    searchHitBackgroundCurrent: const Color(0xff899cac),
    searchHitForeground: const Color(0xff121820),
  );
}

abstract final class JarwoColors {
  static const accent = Color(0xff899cac);
  static const busy = Color(0xff7fb7e0);
  static const ask = Color(0xffd9a54a);
  static const done = Color(0xff88aa97);

  /// The "Working…" indicator, like Claude Code's.
  static const working = Color(0xffd97757);

  /// QA runs and their failures.
  static const qa = Color(0xffd98ca0);
  static Color status(String value) => switch (value) {
    'busy' => busy,
    'ask' => ask,
    'done' => done,
    _ => const Color(0xff9999a5),
  };
}

ThemeData terminalTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final bg = Color(dark ? 0xff0c0c0f : 0xfff4f4f7);
  final surface = Color(dark ? 0xff17171c : 0xffffffff);
  final line = Color(dark ? 0xff2b2b32 : 0xffdedee5);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: JarwoColors.accent,
        brightness: brightness,
        surface: surface,
      ).copyWith(
        primary: JarwoColors.accent,
        onPrimary: const Color(0xff121820),
        outlineVariant: line,
      );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    // One modern page transition for every module: a short fade and slide.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: line),
      ),
    ),
    dividerTheme: DividerThemeData(color: line, space: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: bg,
      showDragHandle: true,
      modalBarrierColor: Colors.black54,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: scheme.onSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}
