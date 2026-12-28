import 'package:flutter/material.dart';

abstract final class AppColors {
  static const accent = Color(0xff899cac);
  static const busy = Color(0xff7fb7e0);
  static const ask = Color(0xffd9a54a);
  static const done = Color(0xff88aa97);

  /// The "Working…" indicator, like Claude Code's.
  static const working = Color(0xffd97757);

  /// QA runs and their failures.
  static const qa = Color(0xffd98ca0);

  /// These colours are made for the dark theme: as text on white they have
  /// to be darker.
  static Color ink(BuildContext context, Color color) =>
      Theme.of(context).brightness == Brightness.dark
      ? color
      : Color.lerp(color, Colors.black, .45)!;

  static Color status(String value) => switch (value) {
    'busy' => busy,
    'ask' => ask,
    'done' => done,
    _ => const Color(0xff9999a5),
  };
}
