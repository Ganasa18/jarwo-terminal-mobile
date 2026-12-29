import 'dart:async';

import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/activity/decision.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/activity/decision_repository.dart';

/// The last answers the PC accepted from this phone, newest first.
class DecisionCubit extends SafeCubit<List<Decision>> {
  DecisionCubit(this._store, this._terminal, PipelineCubit pipeline)
    : super(const []) {
    _watches = [
      _terminal.answered.listen(_onPermission),
      pipeline.decided.listen(_onPipeline),
    ];
    unawaited(_restore());
  }

  static const _keep = 20, _length = 200;

  final DecisionRepository _store;
  final TerminalCubit _terminal;
  late final List<StreamSubscription<Object?>> _watches;

  Future<void> _restore() async {
    final saved = await _store.read();
    if (saved.isNotEmpty) emit([...state, ...saved].take(_keep).toList());
  }

  void _onPermission((AgentPermission, String) answer) {
    final (p, value) = answer;
    final t = _terminal.state;
    final agent = t.session(p.sessionId)?.agent ?? '';
    _add(
      DecisionKind.permission,
      subject: p.command,
      value: value,
      who: t.agent(agent)?.name ?? agent,
      tool: p.tool,
      ref: p.permissionId,
      session: p.sessionId,
    );
  }

  void _onPipeline((PipelineAction, String) answer) {
    final (action, question) = answer;
    final p = action.params;
    switch (action.type) {
      case 'spec_answer':
        _add(
          DecisionKind.answer,
          subject: question,
          value: text(p, 'answer'),
          root: text(p, 'root'),
        );
      case 'pipeline_review_decide':
        _add(
          DecisionKind.review,
          subject: text(p, 'name'),
          value: text(p, 'verdict'),
          who: text(p, 'stage'),
          root: text(p, 'root'),
        );
    }
  }

  void _add(
    DecisionKind kind, {
    required String subject,
    required String value,
    String who = '',
    String tool = '',
    String ref = '',
    String root = '',
    String session = '',
  }) {
    String short(String s) {
      final line = s.trim().replaceAll(RegExp(r'\s+'), ' ');
      return line.length > _length ? '${line.substring(0, _length)}…' : line;
    }

    emit(
      [
        Decision(
          kind: kind,
          at: DateTime.now().millisecondsSinceEpoch,
          subject: short(subject),
          value: short(value),
          who: who,
          tool: tool,
          ref: ref,
          root: root,
          session: session,
        ),
        ...state,
      ].take(_keep).toList(),
    );
    unawaited(_store.write(state));
  }

  /// The answers were for a PC this phone no longer knows.
  void clear() {
    emit(const []);
    unawaited(_store.write(const []));
  }

  @override
  Future<void> close() async {
    for (final w in _watches) {
      await w.cancel();
    }
    return super.close();
  }
}
