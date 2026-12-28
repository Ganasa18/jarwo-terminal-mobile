import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_feed.dart';

class _Store implements CredentialRepository {
  @override
  Future<SavedPc?> read() async => null;
  @override
  Future<void> save(SavedPc value) async {}
  @override
  Future<void> clear() async {}
}

Json _set(String id, int at) => {
  'id': id,
  'session': 's1',
  'title': 'Tes screenshot',
  'at': at,
  'screens': [
    {
      'name': 'Layar',
      'images': [
        {'path': 'a.png', 'theme': 'gelap'},
      ],
    },
  ],
};

class _Pc extends TerminalCubit {
  _Pc() : super(_Store()) {
    emit(
      state.copyWith(
        phase: ConnectionPhase.connected,
        capabilities: const {'designs'},
        error: null,
      ),
    );
  }
  final live = StreamController<DesignSet>.broadcast();
  @override
  Stream<DesignSet> get designs => live.stream;
  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async => {
    'items': [_set('old', 1)],
  };
}

void main() {
  test('a set sent earlier does not stick to the end of the chat', () async {
    final pc = _Pc();
    final feed = DesignFeed(pc, 's1', () {});
    addTearDown(pc.close);
    addTearDown(feed.dispose);
    await pumpEventQueue();
    // Its row is further back than what was loaded.
    final rows = [ChatItem(ChatKind.user, 'halo')];
    expect(feed.items(rows, transcript: true), rows);
    expect(feed.items(rows, transcript: false).last.result, '[design:old]');
    pc.live.add(DesignSet.fromJson(_set('new', 2)));
    await pumpEventQueue();
    expect(feed.items(rows, transcript: true).last.result, '[design:new]');
  });
}
