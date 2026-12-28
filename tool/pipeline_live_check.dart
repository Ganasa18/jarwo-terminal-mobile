// Live check of the Pipeline protocol against a real Jarwo Terminal on the
// PC, using the app's own connection and parsing code. Read-only: it never
// sends a Pipeline action.
//
//   fvm dart run tool/pipeline_live_check.dart <wss://pc.tailnet.ts.net/> <code> [root]
//
// Make a fresh pairing code on the PC first (Remote HP → Buat kode). The run
// pairs as the device "pipeline-check"; remove it on the PC afterwards.
import 'dart:async';
import 'dart:io';

import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/pairing_code.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/pipeline_repository_impl.dart';

class _MemoryStore implements CredentialRepository {
  SavedPc? value;
  @override
  Future<SavedPc?> read() async => value;
  @override
  Future<void> save(SavedPc v) async => value = v;
  @override
  Future<void> clear() async => value = null;
}

var _failures = 0;

void check(bool pass, String description, [String detail = '']) {
  if (!pass) _failures++;
  stdout.writeln(
    '${pass ? 'PASS' : 'FAIL'}: $description${detail.isEmpty ? '' : ' — $detail'}',
  );
}

Future<T?> attempt<T>(String description, Future<T> Function() run) async {
  try {
    final value = await run();
    check(true, description);
    return value;
  } on Object catch (error) {
    check(false, description, '$error');
    return null;
  }
}

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln(
      'usage: dart run tool/pipeline_live_check.dart <wss-url> <code> [root]',
    );
    exit(64);
  }
  final client = TerminalCubit(_MemoryStore());
  final api = PipelineRepositoryImpl(client);
  final events = <Json>[];
  final watch = client.pipelineEvents.listen(events.add);
  try {
    await client.pair(PairingCode.parse(args[0], args[1]), 'pipeline-check');
    for (var i = 0; i < 300 && !client.state.connected; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    check(
      client.state.connected,
      'paired and connected',
      client.state.error?.toString() ?? '',
    );
    if (!client.state.connected) return;

    final caps = client.state.capabilities;
    for (final cap in [
      PipelineCaps.read,
      PipelineCaps.interview,
      PipelineCaps.review,
      PipelineCaps.control,
    ]) {
      check(caps.contains(cap), 'capability $cap advertised');
    }

    // An error must come back with its request_id, not as a timeout.
    final watchError = Stopwatch()..start();
    try {
      await client.request('pipeline_open', {
        'root': '',
        'name': '',
      }, const Duration(seconds: 8));
      check(false, 'invalid pipeline_open is refused');
    } on TimeoutException {
      check(
        false,
        'error frames carry request_id',
        'timed out after ${watchError.elapsed.inSeconds}s',
      );
    } on StateError catch (e) {
      check(true, 'error frames carry request_id', e.message);
    }

    final status = await attempt(
      'pipeline_action_status of an unknown id',
      () => api.status(newOperationId()),
    );
    if (status != null) {
      check(
        status.kind == OutcomeKind.unknown,
        'unknown operation reports unknown',
      );
    }

    final workspaces = client.state.workspaces;
    final root = args.length > 2
        ? args[2]
        : workspaces.isEmpty
        ? ''
        : workspaces.first.path;
    check(root.isNotEmpty, 'a workspace to read', root);
    if (root.isEmpty) return;

    final list = await attempt('pipeline_list $root', () => api.list(root));
    if (list == null) return;
    stdout.writeln(
      '  ${list.blueprints.length} blueprints, ${list.questions.length} waiting questions',
    );
    for (final b in list.blueprints) {
      stdout.writeln(
        '  · ${b.name}: stage ${b.stage}, prd ${b.prd}, alur ${b.alur}, ui ${b.ui}, '
        'cards ${b.cardsDone}/${b.cardsTotal}${b.question ? ', question waiting' : ''}',
      );
    }
    for (final q in list.questions) {
      check(
        q.id > 0 && q.blueprint.isNotEmpty && q.options.isNotEmpty,
        'question ${q.id} is complete',
        q.question,
      );
    }
    if (list.blueprints.isEmpty) {
      stdout.writeln(
        '  (no blueprint: make one on the PC or the phone, then run again)',
      );
      return;
    }

    for (final b in list.blueprints) {
      final opened = await attempt(
        'pipeline_open ${b.name}',
        () => api.open(root, b.name),
      );
      if (opened == null) continue;
      final p = opened.snapshot;
      check(p != null && p.name == b.name, '${b.name}: pipeline payload');
      check(
        p != null && p.revision > 0,
        '${b.name}: revision present',
        '${p?.revision}',
      );
      check(opened.spec != null, '${b.name}: spec payload');
      if (p == null) continue;
      check(p.gates.length == 4, '${b.name}: gates for prd, alur, ui, issues');
      final files =
          opened.spec?.files.map((f) => f.file).toList() ?? const <String>[];
      if (files.contains('PRD.md')) {
        final text = await attempt(
          '${b.name}: pipeline_document PRD.md',
          () => api.document(root, b.name, 'PRD.md'),
        );
        check((text ?? '').trim().isNotEmpty, '${b.name}: PRD.md has text');
      }
      try {
        await api.document(root, b.name, '../../secret.md');
        check(false, '${b.name}: document outside the blueprint refused');
      } on StateError {
        check(true, '${b.name}: document outside the blueprint refused');
      }
      if (p.design.isNotEmpty) {
        final manifest = await attempt(
          '${b.name}: pipeline_ui_manifest',
          () => api.uiManifest(root, b.name),
        );
        if (manifest != null) {
          stdout.writeln(
            '  ${manifest.screens.length} screens in "${manifest.design}"',
          );
          final first = manifest.screens
              .where((s) => s.path.isNotEmpty)
              .firstOrNull;
          if (first != null) {
            final bytes = await attempt(
              '${b.name}: image of "${first.name}"',
              () => api.image(first.path),
            );
            check((bytes?.length ?? 0) > 0, '${b.name}: screen PNG has bytes');
          }
        }
      }
      await attempt(
        '${b.name}: pipeline_subscribe',
        () => api.subscribe(root, b.name),
      );
      await attempt(
        '${b.name}: pipeline_unsubscribe',
        () => api.unsubscribe(root, b.name),
      );
    }
    stdout.writeln('  events seen during the run: ${events.length}');
  } finally {
    await watch.cancel();
    await client.close();
    stdout.writeln(_failures == 0 ? 'ALL PASS' : '$_failures FAILED');
    exitCode = _failures == 0 ? 0 : 1;
  }
}
