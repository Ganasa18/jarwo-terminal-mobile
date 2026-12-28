import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_review_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TurnReviews {
  TurnReviews(this.pc, this.session, this.draft);
  final TerminalCubit pc;
  final String session;
  final ValueChanged<String> draft;
  final _turns = <String, ReviewTurn>{};
  Widget? card(Json? data) {
    if (data == null ||
        text(data, 'turn').isEmpty ||
        objects(data['files']).isEmpty) {
      return null;
    }
    final key = text(data, 'turn');
    final turn = _turns.putIfAbsent(key, () => ReviewTurn(this, data));
    return TurnReviewList(key: ValueKey(key), turn: turn, inline: true);
  }

  void dispose() {
    for (final t in _turns.values) {
      t.dispose();
    }
  }
}

class ReviewTurn extends ChangeNotifier {
  ReviewTurn(this.feed, this.data) {
    unawaited(_load());
  }
  final TurnReviews feed;
  Json data;
  String get key => text(data, 'turn');
  String get pref => 'turnReview.${feed.session}.$key';
  List<Json> get files => objects(data['files']);
  final reviewed = <String>{};
  bool closed = false;
  bool editedLocally = false;
  @override
  void dispose() {
    closed = true;
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final store = await SharedPreferences.getInstance();
      if (!closed && !editedLocally) {
        reviewed.addAll(store.getStringList(pref) ?? []);
        notifyListeners();
      }
    } on Object {
      /* Progress remains available in this chat. */
    }
  }

  void mark(String path) {
    if (!reviewed.add(path)) reviewed.remove(path);
    notifyListeners();
    editedLocally = true;
    unawaited(_save());
  }

  Future<void> _save() async {
    try {
      final store = await SharedPreferences.getInstance();
      await store.setStringList(pref, reviewed.toList());
    } on Object {
      /* In-memory progress still works. */
    }
  }

  Future<Json> call(String type, [Json args = const {}]) =>
      feed.pc.request(type, {'id': feed.session, 'turn': key, ...args});
  void update(Json next) {
    if (closed || next['turn'] != key) return;
    data = next;
    notifyListeners();
  }
}
