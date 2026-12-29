import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';

class PipelineList {
  const PipelineList(this.blueprints, this.questions, [this.setup]);
  final List<BlueprintSummary> blueprints;
  final List<InterviewQuestion> questions;

  /// Null from a PC without `work_log_v1`.
  final AgentSetup? setup;
}

class PipelineOpened {
  const PipelineOpened(this.snapshot, this.spec);
  final PipelineSnapshot? snapshot;
  final BlueprintSpec? spec;

  static PipelineOpened fromJson(Json frame) => PipelineOpened(
    frame['pipeline'] is Json ? PipelineSnapshot.fromJson(frame) : null,
    frame['spec'] is Json
        ? BlueprintSpec.fromJson(frame['spec'] as Json)
        : null,
  );
}
