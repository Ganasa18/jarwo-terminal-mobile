import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';

/// One of a blueprint's documents (PRD.md, USER_FLOW.md…), as text.
class DocumentCubit extends LoadCubit<String> {
  DocumentCubit(
    this._pipeline, {
    required this.root,
    required this.name,
    required this.file,
  });

  final PipelineRepository _pipeline;
  final String root, name, file;

  @override
  Future<String> fetch() => _pipeline.document(root, name, file);
}
