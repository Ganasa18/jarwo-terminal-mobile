import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';

/// A change sent to the PC whose result never came back (timeout or a
/// dropped connection). It is checked by its operation id, never resent.
class UncertainAction {
  const UncertainAction({
    required this.operationId,
    required this.label,
    required this.blueprint,
    required this.sentMs,
  });
  final String operationId, label, blueprint;
  final int sentMs;
}

class PipelineState {
  const PipelineState({
    this.root = '',
    this.blueprints = const [],
    this.questions = const [],
    this.listLoading = false,
    this.listError,
    this.listSyncedMs = 0,
    this.openName = '',
    this.snapshot,
    this.spec,
    this.openLoading = false,
    this.openError,
    this.openSyncedMs = 0,
    this.busy = const {},
    this.uncertain = const [],
    this.online = false,
    this.capabilities = const {},
    this.demo = false,
  });

  /// The workspace on the PC (its path), as `workspaces` lists it.
  final String root;
  final List<BlueprintSummary> blueprints;

  /// Interview questions waiting in this workspace.
  final List<InterviewQuestion> questions;
  final bool listLoading;
  final String? listError;
  final int listSyncedMs;

  /// The blueprint on screen; its data stays as a cache while offline.
  final String openName;
  final PipelineSnapshot? snapshot;
  final BlueprintSpec? spec;
  final bool openLoading;
  final String? openError;
  final int openSyncedMs;

  /// Buttons whose action is on its way to the PC.
  final Set<String> busy;
  final List<UncertainAction> uncertain;
  final bool online, demo;
  final Set<String> capabilities;

  bool can(String capability) => demo || capabilities.contains(capability);

  /// Actions need the PC: never queued while offline.
  bool canAct(String capability) => online && can(capability);

  InterviewQuestion? questionFor(String blueprint) =>
      questions.where((q) => q.blueprint == blueprint).firstOrNull ??
      (spec?.name == blueprint ? spec?.question : null);

  PipelineState copy({
    String? root,
    List<BlueprintSummary>? blueprints,
    List<InterviewQuestion>? questions,
    bool? listLoading,
    String? Function()? listError,
    int? listSyncedMs,
    String? openName,
    PipelineSnapshot? Function()? snapshot,
    BlueprintSpec? Function()? spec,
    bool? openLoading,
    String? Function()? openError,
    int? openSyncedMs,
    Set<String>? busy,
    List<UncertainAction>? uncertain,
    bool? online,
    Set<String>? capabilities,
    bool? demo,
  }) => PipelineState(
    root: root ?? this.root,
    blueprints: blueprints ?? this.blueprints,
    questions: questions ?? this.questions,
    listLoading: listLoading ?? this.listLoading,
    listError: listError == null ? this.listError : listError(),
    listSyncedMs: listSyncedMs ?? this.listSyncedMs,
    openName: openName ?? this.openName,
    snapshot: snapshot == null ? this.snapshot : snapshot(),
    spec: spec == null ? this.spec : spec(),
    openLoading: openLoading ?? this.openLoading,
    openError: openError == null ? this.openError : openError(),
    openSyncedMs: openSyncedMs ?? this.openSyncedMs,
    busy: busy ?? this.busy,
    uncertain: uncertain ?? this.uncertain,
    online: online ?? this.online,
    capabilities: capabilities ?? this.capabilities,
    demo: demo ?? this.demo,
  );
}
