import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Unsent message text per session, kept on the phone so it survives the
/// app being closed. Pictures are too large for this and stay in memory.
class DraftStore {
  const DraftStore._();

  static const _key = 'jarwo_terminal.drafts.v1';

  /// Drafts of sessions long gone are dropped beyond this many.
  static const _limit = 30;

  static Future<Map<String, String>> _all(SharedPreferences prefs) async {
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
    } on Object {
      return {};
    }
  }

  static Future<String> read(String id) async {
    final prefs = await SharedPreferences.getInstance();
    return (await _all(prefs))[id] ?? '';
  }

  static Future<void> write(String id, String text) async {
    final prefs = await SharedPreferences.getInstance();
    final drafts = await _all(prefs)
      ..remove(id);
    if (text.trim().isNotEmpty) drafts[id] = text;
    while (drafts.length > _limit) {
      drafts.remove(drafts.keys.first);
    }
    await prefs.setString(_key, jsonEncode(drafts));
  }
}
