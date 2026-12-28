import 'dart:async';

import 'package:jarwo_terminal_mobile/bloc/session/agent_edits_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_edit.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';

/// What came of a decision: the PC's [problem] (a short code or a message,
/// empty when it worked) and how many files "all" had to leave alone.
typedef EditOutcome = ({String problem, int left});

/// The edits of a session's agent, to accept or to put back.
class AgentEditsCubit extends SafeCubit<AgentEditsState> {
  AgentEditsCubit(this._pc, this.session) : super(const AgentEditsState());

  /// Said by a PC that has it.
  static const capability = 'agent_edits_v1';

  /// Files whose code shows without a tap.
  static const _firstOpen = 3;

  /// The PC answers one review request at a time.
  static const _busy = 'Tinjauan lain masih berjalan. Coba lagi.';

  final PcClient _pc;
  final String session;
  Future<void> _line = Future.value();
  bool _started = false;

  /// Reads the list. [code]: the page is open, so patches are read too.
  Future<void> load({bool code = false}) async {
    if (state.error != null) emit(state.copyWith(loading: true, error: null));
    try {
      final data = await _ask('edits', {if (code) 'others': true});
      _take(data);
    } on Object catch (error) {
      // What is shown stays; the next reading tries again.
      emit(
        state.copyWith(
          loading: false,
          error: state.files.isEmpty ? error : null,
        ),
      );
      return;
    }
    if (!code) return;
    if (!_started) {
      _started = true;
      emit(
        state.copyWith(
          open: {
            ...state.open,
            for (final file in state.waiting.take(_firstOpen)) file.key,
          },
        ),
      );
    }
    await _patches();
  }

  Future<void> toggle(AgentEdit file) async {
    final open = {...state.open};
    if (!open.remove(file.key)) open.add(file.key);
    emit(state.copyWith(open: open));
    await _patches();
  }

  /// Asks again for the patches that did not come.
  Future<void> retry() => _patches(again: true);

  /// Without a [file] it is about everything that waits.
  Future<EditOutcome> decide(
    EditAction action, {
    AgentEdit? file,
    int? part,
    String? stamp,
    bool force = false,
  }) async {
    if (state.deciding) return (problem: '', left: 0);
    emit(state.copyWith(deciding: true));
    var outcome = (problem: '', left: 0);
    try {
      final data = await _ask('edit_decide', {
        'action': action.name,
        'path': ?file?.path,
        'part': ?part,
        if (file != null && action != EditAction.undo)
          'stamp': stamp ?? file.stamp,
        if (force) 'force': true,
      });
      _take(data);
      if (file != null) {
        final now = state.files.where((f) => f.key == file.key).firstOrNull;
        final open = {...state.open};
        if (now == null || now.decision != EditDecision.waiting) {
          open.remove(file.key);
        } else if (action == EditAction.undo) {
          open.add(file.key);
        }
        emit(state.copyWith(open: open));
      }
      outcome = (problem: '', left: number(data, 'left'));
    } on StateError catch (error) {
      outcome = (problem: error.message, left: 0);
    } on Object catch (error) {
      outcome = (problem: '$error', left: 0);
    }
    emit(state.copyWith(deciding: false));
    if (outcome.problem.isEmpty) {
      await _patches();
    } else {
      unawaited(load(code: true));
    }
    return outcome;
  }

  void _take(Json data) {
    final files = [for (final row in objects(data['files'])) AgentEdit.of(row)];
    final keys = {for (final file in files) file.key};
    emit(
      state.copyWith(
        loading: false,
        error: null,
        files: files,
        locked: data['locked'] == true,
        others: data['others'] == null ? state.others : number(data, 'others'),
        turns: {
          for (final row in objects(data['turns']))
            text(row, 'turn'): TurnStand(
              number(row, 'waiting'),
              number(row, 'kept'),
              number(row, 'reverted'),
            ),
        },
        open: state.open.intersection(keys),
        diffs: {
          for (final MapEntry(:key, :value) in state.diffs.entries)
            if (keys.contains(key)) key: value,
        },
      ),
    );
  }

  /// The patches of open files that are missing or old. [again]: also those
  /// that failed.
  Future<void> _patches({bool again = false}) async {
    for (final file in state.files) {
      if (isClosed) return;
      if (!state.open.contains(file.key)) continue;
      final known = state.diffs[file.key];
      if (known != null &&
          known.mark == file.mark &&
          !(again && known.error != null)) {
        continue;
      }
      // The old code stays until the new one is here.
      _put(
        file,
        EditDiff(
          mark: file.mark,
          loading: true,
          hunks: known?.hunks ?? const [],
        ),
      );
      try {
        final data = await _ask('edit_diff', {
          'path': file.path,
          if (file.running) 'running': true,
        });
        _put(file, EditDiff.of(data, file.mark));
      } on Object catch (error) {
        _put(file, EditDiff(mark: file.mark, error: error));
      }
    }
  }

  void _put(AgentEdit file, EditDiff diff) =>
      emit(state.copyWith(diffs: {...state.diffs, file.key: diff}));

  Future<Json> _ask(String type, Json args) {
    final answer = _line.then((_) => _try(type, args));
    _line = answer.then((_) {}, onError: (_) {});
    return answer;
  }

  Future<Json> _try(String type, Json args) async {
    for (var tries = 0; ; tries++) {
      try {
        return await _pc.request(type, {'id': session, ...args});
      } on StateError catch (error) {
        if (error.message != _busy || tries >= 5 || isClosed) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
  }
}
