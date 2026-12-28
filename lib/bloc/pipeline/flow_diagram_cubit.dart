import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';

/// One flow diagram of a blueprint, from the shapes the PC keeps.
class FlowDiagramCubit extends LoadCubit<FlowDiagram> {
  FlowDiagramCubit(
    this._pipeline, {
    required this.root,
    required this.blueprint,
    required this.diagram,
  });

  final PipelineRepository _pipeline;
  final String root, blueprint, diagram;

  @override
  Future<FlowDiagram> fetch() => _pipeline.diagram(root, blueprint, diagram);
}
