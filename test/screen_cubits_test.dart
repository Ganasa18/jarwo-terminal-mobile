import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/design_screens_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/session/changes_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/ui_manifest.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';

class _Pc implements PcClient {
  final asked = <String>[];
  final diffs = <Completer<Json>>[];

  @override
  Future<Json> request(
    String type, [
    Json data = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) {
    asked.add(type);
    if (type == 'files') {
      return Future.value({
        'changes': [
          {'path': 'lib/a.dart', 'status': 'M'},
          ['b.txt', 'A'],
        ],
      });
    }
    diffs.add(Completer());
    return diffs.last.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Pipeline implements PipelineRepository {
  int images = 0;
  bool lost = false;

  @override
  Future<UiManifest> uiManifest(String root, String name) => lost
      ? Future.error(StateError('offline'))
      : Completer<UiManifest>().future;

  @override
  Future<Uint8List?> image(String path) async {
    images++;
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _patch = '@@ -1,2 +1,2 @@\n-old\n+new\n+more\n';

void main() {
  test('a file asks for its diff once and counts when all are known', () async {
    final pc = _Pc();
    final cubit = ChangesCubit(pc, 's1');
    await cubit.load();
    expect(cubit.state.files.map((f) => f.path), ['lib/a.dart', 'b.txt']);
    expect(cubit.state.counts, isNull);

    final opening = cubit.toggle('lib/a.dart');
    expect(cubit.state.diffs['lib/a.dart']!.loading, isTrue);
    pc.diffs.single.complete({'patch': _patch});
    await opening;
    expect(cubit.state.diffs['lib/a.dart']!.added, 2);
    expect(cubit.state.counts, isNull, reason: 'b.txt is not read yet');

    await cubit.toggle('lib/a.dart');
    expect(cubit.state.open, isEmpty);
    await cubit.toggle('lib/a.dart');
    expect(pc.asked.where((t) => t == 'file_diff'), hasLength(1));

    final second = cubit.toggle('b.txt');
    pc.diffs.last.complete({'patch': _patch});
    await second;
    expect(cubit.state.counts, (4, 2));
    await cubit.close();
  });

  test(
    'a failed diff is asked again; one from before a reload is dropped',
    () async {
      final pc = _Pc();
      final cubit = ChangesCubit(pc, 's1');
      await cubit.load();
      final failing = cubit.toggle('b.txt');
      pc.diffs.last.completeError(StateError('offline'));
      await failing;
      expect(cubit.state.diffs['b.txt']!.error, isStateError);

      await cubit.toggle('b.txt');
      final again = cubit.toggle('b.txt');
      expect(pc.diffs, hasLength(2));
      await cubit.load();
      pc.diffs.last.complete({'patch': _patch});
      await again;
      expect(cubit.state.diffs, isEmpty);
      await cubit.close();
    },
  );

  test('design screens: a first failure is said, pictures come once', () async {
    final api = _Pipeline()..lost = true;
    final cubit = DesignScreensCubit(api, root: 'r', name: 'n');
    await cubit.watch();
    expect(cubit.state, isA<Failed<UiManifest>>());
    await cubit.image('a.png');
    await cubit.image('a.png');
    expect(api.images, 1);
    await cubit.close();
  });
}
