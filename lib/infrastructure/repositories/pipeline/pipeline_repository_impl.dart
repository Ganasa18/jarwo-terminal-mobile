import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';

/// Capabilities the PC advertises for Pipeline (proposed protocol; see
/// docs/PIPELINE_TERMINAL_INTEGRATION.md). Never guess support.
abstract final class PipelineCaps {
  static const read = 'pipeline_read_v1';
  static const review = 'pipeline_review_v1';
  static const control = 'pipeline_control_v1';
  static const interview = 'spec_v1';

  /// Flow diagrams read as shapes (`pipeline_diagram`).
  static const diagram = 'pipeline_diagram_v1';

  /// Archive a blueprint, empty its Kanban (`pipeline_archive`,
  /// `pipeline_cards_clear`).
  static const manage = 'pipeline_manage_v1';
}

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

class UiScreen {
  UiScreen.fromJson(Json j)
    : name = text(j, 'name'),
      path = text(j, 'path'),
      width = number(j, 'width'),
      height = number(j, 'height'),
      flows = strings(j['flows']);
  final String name, path;
  final int width, height;
  final List<String> flows;
}

class UiManifest {
  UiManifest.fromJson(Json j)
    : design = text(j, 'design'),
      version = text(j, 'version'),
      drawing = j['drawing'] == true,
      screens = objects(j['screens']).map(UiScreen.fromJson).toList();
  final String design, version;

  /// The PC is still drawing: screens without a picture get one later.
  final bool drawing;
  final List<UiScreen> screens;
}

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

abstract class PipelineApi {
  bool get demo => false;
  Stream<Json> get events;
  Future<PipelineList> list(String root);
  Future<PipelineOpened> open(String root, String name);
  Future<String> document(String root, String name, String file);
  Future<UiManifest> uiManifest(String root, String name);
  Future<Uint8List?> image(String path);
  Future<FlowDiagram> diagram(String root, String name, String diagram);
  Future<void> subscribe(String root, String name);
  Future<void> unsubscribe(String root, String name);

  /// Sends once. A timeout or a lost connection is [OutcomeKind.unknown]:
  /// the caller asks [status] later and never sends the action again.
  Future<ActionOutcome> act(PipelineAction action, String operationId);
  Future<ActionOutcome> status(String operationId);
}

String newOperationId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256),
  ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// The PC over the paired WebSocket, through [TerminalCubit.request].
class RemotePipelineApi implements PipelineApi {
  RemotePipelineApi(this._client);
  final TerminalCubit _client;

  @override
  bool get demo => false;

  @override
  Stream<Json> get events => _client.pipelineEvents;

  @override
  Future<PipelineList> list(String root) async {
    final frame = await _client.request('pipeline_list', {'root': root});
    return PipelineList(
      objects(frame['blueprints']).map(BlueprintSummary.fromJson).toList(),
      objects(frame['questions']).map(InterviewQuestion.fromJson).toList(),
    );
  }

  @override
  Future<PipelineOpened> open(String root, String name) async =>
      PipelineOpened.fromJson(
        await _client.request('pipeline_open', {'root': root, 'name': name}),
      );

  @override
  Future<String> document(String root, String name, String file) async {
    final frame = await _client.request('pipeline_document', {
      'root': root,
      'name': name,
      'file': file,
    });
    return text(frame, 'text');
  }

  @override
  Future<UiManifest> uiManifest(String root, String name) async =>
      UiManifest.fromJson(
        await _client.request('pipeline_ui_manifest', {
          'root': root,
          'name': name,
          'partial': true,
        }, const Duration(minutes: 1)),
      );

  @override
  Future<Uint8List?> image(String path) async {
    if (!_client.state.capabilities.contains('image')) return null;
    final frame = await _client.request('image', {
      'path': path,
    }, const Duration(minutes: 1));
    final data = text(frame, 'data');
    return data.isEmpty ? null : base64Decode(data);
  }

  @override
  Future<FlowDiagram> diagram(String root, String name, String diagram) async {
    final frame = await _client.request('pipeline_diagram', {
      'root': root,
      'name': name,
      'diagram': diagram,
    });
    final doc = frame['diagram'];
    return FlowDiagram.fromJson(doc is Json ? doc : const {});
  }

  @override
  Future<void> subscribe(String root, String name) =>
      _client.request('pipeline_subscribe', {'root': root, 'name': name});

  @override
  Future<void> unsubscribe(String root, String name) =>
      _client.request('pipeline_unsubscribe', {'root': root, 'name': name});

  @override
  Future<ActionOutcome> act(PipelineAction action, String operationId) async {
    try {
      final frame = await _client.request(action.type, {
        ...action.params,
        'operation_id': operationId,
      }, const Duration(seconds: 45));
      return ActionOutcome(
        OutcomeKind.done,
        opened: frame['pipeline'] is Json || frame['spec'] is Json
            ? PipelineOpened.fromJson(frame)
            : null,
      );
    } on TimeoutException {
      return const ActionOutcome(OutcomeKind.unknown);
    } on StateError catch (error) {
      final message = error.message;
      // Sent, then the connection dropped before the reply: the PC may
      // have done it. Not sent at all is a plain failure.
      if (message == lostAfterSend) {
        return const ActionOutcome(OutcomeKind.unknown);
      }
      return ActionOutcome(OutcomeKind.failed, message: message);
    }
  }

  @override
  Future<ActionOutcome> status(String operationId) async {
    final frame = await _client.request('pipeline_action_status', {
      'operation_id': operationId,
    });
    return switch (text(frame, 'status')) {
      'done' => ActionOutcome(
        OutcomeKind.done,
        opened: frame['pipeline'] is Json
            ? PipelineOpened.fromJson(frame)
            : null,
      ),
      'failed' => ActionOutcome(
        OutcomeKind.failed,
        message: text(frame, 'message', 'PC menolak tindakan ini.'),
      ),
      _ => const ActionOutcome(OutcomeKind.unknown),
    };
  }

  /// [TerminalCubit] fails in-flight requests with this text on a drop.
  static const lostAfterSend =
      'Koneksi terputus. Periksa hasil di PC sebelum mencoba lagi.';
}
