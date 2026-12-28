import 'dart:convert';

import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/activity/decision.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/activity/decision_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DecisionRepositoryImpl implements DecisionRepository {
  const DecisionRepositoryImpl();

  static const _key = 'jarwo_terminal.decisions';

  @override
  Future<List<Decision>> read() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      if (saved == null) return const [];
      return objects(jsonDecode(saved)).map(Decision.fromJson).toList();
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> write(List<Decision> decisions) async {
    try {
      final store = await SharedPreferences.getInstance();
      await store.setString(
        _key,
        jsonEncode([for (final d in decisions) d.toJson()]),
      );
    } on Object {
      // The list still holds for this run.
    }
  }
}
