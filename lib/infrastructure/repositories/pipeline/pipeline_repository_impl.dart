import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_opened.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/ui_manifest.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';

/// The PC over the paired WebSocket, through [TerminalCubit.request].
class PipelineRepositoryImpl implements PipelineRepository {
  PipelineRepositoryImpl(this._client);
  final PcClient _client;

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
      frame['setup'] is Json
          ? AgentSetup.fromJson(frame['setup'] as Json)
          : null,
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
    if (!_client.capabilities.contains('image')) return null;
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
  Future<List<BoardLog>> logs(String root) async {
    final frame = await _client.request('pipeline_log', {'root': root});
    return [
      for (final b in objects(frame['boards'])) BoardLog.fromJson(root, b),
    ];
  }

  @override
  Future<CardLog> cardLog(String root, String name, String id) async =>
      CardLog.fromJson(
        await _client.request('pipeline_log', {
          'root': root,
          'name': name,
          'id': id,
        }),
      );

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
