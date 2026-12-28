import 'dart:math';

import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_opened.dart';

/// One change the owner asks the PC to make. [key] names the button, so a
/// second tap while the first is on its way does nothing.
class PipelineAction {
  const PipelineAction(this.type, this.params, {required this.key});
  final String type;
  final Json params;
  final String key;
}

enum OutcomeKind { done, failed, unknown }

class ActionOutcome {
  const ActionOutcome(this.kind, {this.message = '', this.opened});
  final OutcomeKind kind;
  final String message;
  final PipelineOpened? opened;
  bool get ok => kind == OutcomeKind.done;
}

String newOperationId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256),
  ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
