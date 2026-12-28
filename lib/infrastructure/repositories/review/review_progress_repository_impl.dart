import 'package:jarwo_terminal_mobile/domain/repositories/review/review_progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReviewProgressRepositoryImpl implements ReviewProgressRepository {
  const ReviewProgressRepositoryImpl();

  static String _key(String session, String turn) =>
      'turnReview.$session.$turn';

  @override
  Future<List<String>> reviewed(String session, String turn) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_key(session, turn)) ?? const [];
    } on Object {
      // Progress remains available in this chat.
      return const [];
    }
  }

  @override
  Future<void> save(String session, String turn, List<String> paths) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key(session, turn), paths);
    } on Object {
      // In-memory progress still works.
    }
  }
}
