/// The choices this phone keeps between runs. Reading or writing never
/// throws: without storage a choice holds for this run only.
abstract interface class SettingsRepository {
  Future<String?> languageCode();
  Future<void> saveLanguageCode(String code);

  /// The session open in Chat when the app was last used, or empty.
  Future<String> activeSession();
  Future<void> saveActiveSession(String id);

  Future<List<String>> pinnedSessions();
  Future<void> savePinnedSessions(List<String> ids);

  /// Whether the terminal shows its second row of keys.
  Future<bool> expandedKeys();
  Future<void> saveExpandedKeys(bool expanded);
}
