import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/domain/chat.dart';
import 'package:jarwo_terminal_mobile/domain/credentials.dart';
import 'package:jarwo_terminal_mobile/domain/design.dart';
import 'package:jarwo_terminal_mobile/modules/sessions/controllers/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/modules/sessions/views/widgets/design_feed.dart';

class _Store implements CredentialStore {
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
      state.copy(
        phase: ConnectionPhase.connected,
        capabilities: const {'designs'},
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
