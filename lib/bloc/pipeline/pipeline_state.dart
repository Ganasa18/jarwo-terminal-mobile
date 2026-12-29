import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_opened.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/uncertain_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';

part 'pipeline_state.freezed.dart';

/// `equal: false`: every emit reaches the listeners, and the notifications
/// tell a new answer from the PC by the identity of its lists.
@Freezed(equal: false, makeCollectionsUnmodifiable: false)
abstract class PipelineState with _$PipelineState {
  const factory PipelineState({
    /// The workspace on the PC (its path), as `workspaces` lists it.
    @Default('') String root,
    @Default(<BlueprintSummary>[]) List<BlueprintSummary> blueprints,

    /// Interview questions waiting in this workspace.
    @Default(<InterviewQuestion>[]) List<InterviewQuestion> questions,

    /// How this workspace's agents are set up on the PC; null when unknown.
    AgentSetup? setup,

    /// The other workspaces' lists by path, for Activity.
    @Default(<String, PipelineList>{}) Map<String, PipelineList> elsewhere,
    @Default(false) bool listLoading,
    String? listError,
    @Default(0) int listSyncedMs,

    /// The blueprint on screen; its data stays as a cache while offline.
    @Default('') String openName,
    PipelineSnapshot? snapshot,
    BlueprintSpec? spec,
    @Default(false) bool openLoading,
    String? openError,
    @Default(0) int openSyncedMs,

    /// Buttons whose action is on its way to the PC.
    @Default(<String>{}) Set<String> busy,
    @Default(<UncertainAction>[]) List<UncertainAction> uncertain,
    @Default(false) bool online,
    @Default(<String>{}) Set<String> capabilities,
    @Default(false) bool demo,
  }) = _PipelineState;

  const PipelineState._();

  bool can(String capability) => demo || capabilities.contains(capability);

  /// Actions need the PC: never queued while offline.
  bool canAct(String capability) => online && can(capability);

  InterviewQuestion? questionFor(String blueprint) =>
      questions.where((q) => q.blueprint == blueprint).firstOrNull ??
      (spec?.name == blueprint ? spec?.question : null);
}
