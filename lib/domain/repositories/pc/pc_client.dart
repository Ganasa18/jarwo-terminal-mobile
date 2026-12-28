import 'package:jarwo_terminal_mobile/core/utils/json.dart';

/// Asking the paired PC something and hearing what changes there.
abstract interface class PcClient {
  /// What this PC's version can do (`image`, `permissions`, `file_diff`…).
  Set<String> get capabilities;

  /// Pipeline and interview changes the PC announces. Fetch fresh state.
  Stream<Json> get pipelineEvents;

  /// One question, one answer. Never queued, sent again or replayed.
  Future<Json> request(String type, [Json params, Duration timeout]);
}
