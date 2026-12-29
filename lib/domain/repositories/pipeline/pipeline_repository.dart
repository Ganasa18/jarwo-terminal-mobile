import 'dart:async';
import 'dart:typed_data';

import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_opened.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/ui_manifest.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';

abstract class PipelineRepository {
  bool get demo => false;
  Stream<Json> get events;
  Future<PipelineList> list(String root);
  Future<PipelineOpened> open(String root, String name);
  Future<String> document(String root, String name, String file);
  Future<UiManifest> uiManifest(String root, String name);
  Future<Uint8List?> image(String path);
  Future<FlowDiagram> diagram(String root, String name, String diagram);
  Future<List<BoardLog>> logs(String root);
  Future<CardLog> cardLog(String root, String name, String id);
  Future<void> subscribe(String root, String name);
  Future<void> unsubscribe(String root, String name);

  /// Sends once. A timeout or a lost connection is [OutcomeKind.unknown]:
  /// the caller asks [status] later and never sends the action again.
  Future<ActionOutcome> act(PipelineAction action, String operationId);
  Future<ActionOutcome> status(String operationId);
}
