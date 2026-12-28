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
