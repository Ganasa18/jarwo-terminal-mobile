
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';

class PipelineList {
  const PipelineList(this.blueprints, this.questions);
  final List<BlueprintSummary> blueprints;
  final List<InterviewQuestion> questions;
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
