import 'dart:convert';

import 'package:jarwo_terminal_mobile/domain/repositories/draft/draft_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DraftRepositoryImpl implements DraftRepository {
  const DraftRepositoryImpl();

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

  @override
  Future<String> read(String session) async {
    final prefs = await SharedPreferences.getInstance();
    return (await _all(prefs))[session] ?? '';
  }

  @override
  Future<void> write(String session, String text) async {
    final prefs = await SharedPreferences.getInstance();
    final drafts = await _all(prefs)
      ..remove(session);
    if (text.trim().isNotEmpty) drafts[session] = text;
    while (drafts.length > _limit) {
      drafts.remove(drafts.keys.first);
    }
    await prefs.setString(_key, jsonEncode(drafts));
  }
}
