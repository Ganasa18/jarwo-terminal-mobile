import 'package:jarwo_terminal_mobile/domain/repositories/settings/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl();

  static const _language = 'jarwo_terminal.interface_language';
  static const _active = 'jarwo_terminal.active_session';
  static const _pinned = 'jarwo_terminal.pinned_sessions';
  static const _keys = 'terminal.expandedKeys';

  Future<T> _read<T>(T Function(SharedPreferences) read, T otherwise) async {
    try {
      return read(await SharedPreferences.getInstance());
    } on Object {
      return otherwise;
    }
  }

  Future<void> _write(Future<bool> Function(SharedPreferences) write) async {
    try {
      await write(await SharedPreferences.getInstance());
    } on Object {
      // The choice still holds for this run.
    }
  }

  @override
  Future<String?> languageCode() => _read((p) => p.getString(_language), null);

  @override
  Future<void> saveLanguageCode(String code) =>
      _write((p) => p.setString(_language, code));

  @override
  Future<String> activeSession() =>
      _read((p) => p.getString(_active) ?? '', '');

  @override
  Future<void> saveActiveSession(String id) =>
      _write((p) => id.isEmpty ? p.remove(_active) : p.setString(_active, id));

  @override
  Future<List<String>> pinnedSessions() =>
      _read((p) => p.getStringList(_pinned) ?? const [], const []);

  @override
  Future<void> savePinnedSessions(List<String> ids) =>
      _write((p) => p.setStringList(_pinned, ids));

  @override
  Future<bool> expandedKeys() => _read((p) => p.getBool(_keys) ?? true, true);

  @override
  Future<void> saveExpandedKeys(bool expanded) =>
      _write((p) => p.setBool(_keys, expanded));
}
