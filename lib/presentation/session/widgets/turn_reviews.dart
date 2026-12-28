import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/review/review_progress_repository.dart';
import 'package:jarwo_terminal_mobile/injection/injector.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_review_list.dart';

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
  final _progress = inject<ReviewProgressRepository>();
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
    final seen = await _progress.reviewed(feed.session, key);
    if (closed || editedLocally) return;
    reviewed.addAll(seen);
    notifyListeners();
  }

  void mark(String path) {
    if (!reviewed.add(path)) reviewed.remove(path);
    notifyListeners();
    editedLocally = true;
    unawaited(_progress.save(feed.session, key, reviewed.toList()));
  }

  Future<Json> call(String type, [Json args = const {}]) =>
      feed.pc.request(type, {'id': feed.session, 'turn': key, ...args});
  void update(Json next) {
    if (closed || next['turn'] != key) return;
    data = next;
    notifyListeners();
  }
}
