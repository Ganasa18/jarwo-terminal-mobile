import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_edit.dart';

part 'agent_edits_state.freezed.dart';

/// What the agent of a session changed, and the patches opened so far.
@Freezed(equal: false, makeCollectionsUnmodifiable: false)
abstract class AgentEditsState with _$AgentEditsState {
  const factory AgentEditsState({
    @Default(true) bool loading,
    Object? error,
    @Default(<AgentEdit>[]) List<AgentEdit> files,

    /// By turn id.
    @Default(<String, TurnStand>{}) Map<String, TurnStand> turns,

    /// A Kanban card's worker: the board decides, here it is only read.
    @Default(false) bool locked,

    /// Changed files Git sees that no agent's record names.
    @Default(0) int others,
    @Default(<String, EditDiff>{}) Map<String, EditDiff> diffs,

    /// Keys of the files whose code shows.
    @Default(<String>{}) Set<String> open,

    /// A decision is on its way to the PC.
    @Default(false) bool deciding,
  }) = _AgentEditsState;

  const AgentEditsState._();

  List<AgentEdit> get waiting => [
    for (final file in files)
      if (file.waiting) file,
  ];
  int get decided =>
      files.where((f) => f.decision != EditDecision.waiting).length;
}
