import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/session/agent_edits_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/review/review_progress_repository.dart';
import 'package:jarwo_terminal_mobile/injection/injector.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_changes_line.dart';

class TurnReviews {
  TurnReviews(this.pc, this.session, this.draft, {VoidCallback? openChanges})
    : openChanges = openChanges ?? _nowhere;
  static void _nowhere() {}
  final TerminalCubit pc;
  final String session;
  final ValueChanged<String> draft;

  /// To the page where the agent's edits are accepted or put back.
  final VoidCallback openChanges;

  /// How each turn's files stand.
  late final edits = AgentEditsCubit(pc, session);

  /// The PC has the list of edits to decide on.
  bool get decides =>
      pc.state.capabilities.contains(AgentEditsCubit.capability);
  final _turns = <String, ReviewTurn>{};
  Widget? card(Json? data) {
    if (data == null ||
        text(data, 'turn').isEmpty ||
        objects(data['files']).isEmpty && number(data, 'others') == 0) {
      return null;
    }
    final key = text(data, 'turn');
    final turn = _turns.putIfAbsent(key, () {
      refresh();
      return ReviewTurn(this, data);
    });
    return TurnChangesLine(key: ValueKey(key), turn: turn);
  }

  Timer? _soon;

  /// Many turns arrive at once when a conversation opens: one question.
  void refresh() {
    if (!decides) return;
    _soon?.cancel();
    _soon = Timer(
      const Duration(milliseconds: 200),
      () => unawaited(edits.load()),
    );
  }

  void dispose() {
    _soon?.cancel();
    unawaited(edits.close());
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
