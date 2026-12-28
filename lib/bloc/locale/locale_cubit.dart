import 'dart:async';

import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/settings/settings_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// The interface language, Indonesian until the owner picks another.
class LocaleCubit extends SafeCubit<InterfaceLanguage> {
  LocaleCubit(this._settings) : super(InterfaceLanguage.indonesian);

  final SettingsRepository _settings;
  bool _selected = false;

  Future<void> restore() async {
    final language = InterfaceLanguage.fromCode(await _settings.languageCode());
    // A choice made while the setting was being read wins.
    if (!_selected) emit(language);
  }

  void select(InterfaceLanguage language) {
    _selected = true;
    emit(language);
    unawaited(_settings.saveLanguageCode(language.code));
  }
}
