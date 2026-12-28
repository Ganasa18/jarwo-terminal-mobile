import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';

/// Follows the phone until the owner switches; the switch holds for this run.
class ThemeCubit extends SafeCubit<ThemeMode> {
  ThemeCubit() : super(ThemeMode.system);

  /// [platform] is the phone's own brightness, used while following it.
  void toggle(Brightness platform) {
    final dark =
        state == ThemeMode.dark ||
        (state == ThemeMode.system && platform == Brightness.dark);
    emit(dark ? ThemeMode.light : ThemeMode.dark);
  }
}
