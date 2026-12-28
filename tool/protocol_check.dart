// Dependency-light integration check for restricted hosts. Uses production
// connection code against an actual loopback WebSocket, without Flutter UI.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/pairing_code.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_chunk.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';

class _MemoryStore implements CredentialRepository {
  SavedPc? value;
  @override
  Future<SavedPc?> read() async => value;
  @override
  Future<void> save(SavedPc v) async {
    value = v;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

void check(bool pass, String description) {
  if (!pass) throw StateError('FAIL: $description');
  stdout.writeln('PASS: $description');
}

Future<void> until(bool Function() condition) async {
  for (var i = 0; i < 200; i++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  throw StateError('Protocol timeout');
}

Future<void> main() async {
  var rejected = false;
  try {
    PairingCode.parse('ws://remote.ts.net/', '12345678');
  } on FormatException {
    rejected = true;
  }
  check(rejected, 'insecure remote URL rejected');
  check(
    PairingCode.fromQr(
          jsonEncode({
            'app': 'jarwo-terminal',
            'url': 'wss://pc.tailnet.ts.net/',
            'code': '12345678',
          }),
        ).code ==
        '12345678',
    'Buddy QR decoded',
  );
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final received = <Map<String, dynamic>>[];
  final sockets = <WebSocket>[];
  var rejectHello = false;
  server.listen((request) async {
    final socket = await WebSocketTransformer.upgrade(request);
    sockets.add(socket);
    socket.listen((Object? raw) {
      final frame = jsonDecode(raw! as String) as Map<String, dynamic>;
      received.add(frame);
      if (frame['type'] == 'pair') {
        socket.add(jsonEncode({'type': 'paired', 'token': 'fixture-only'}));
      }
      if (frame['type'] == 'pair' || frame['type'] == 'hello') {
        socket.add(
          jsonEncode(
            rejectHello
                ? {'type': 'error', 'message': 'token dicabut'}
                : {
                    'type': 'sessions',
                    'pc': 'FIXTURE-PC',
                    'sessions': <Object>[],
                    'workspaces': <Object>[],
                  },
          ),
        );
      }
      if (frame['type'] == 'attach') {
        socket.add(
          jsonEncode({
            'type': 'snapshot',
            'id': frame['id'],
            'seq': 5,
            'data': 'hello',
          }),
        );
      }
    });
  });
  final store = _MemoryStore();
  final client = TerminalCubit(
    store,
    retryDelay: const Duration(milliseconds: 20),
  );
  final chunks = <TerminalChunk>[];
  final output = client.output.listen(chunks.add);
  try {
    await client.pair(
      PairingCode.parse('ws://127.0.0.1:${server.port}/', '12345678'),
      'fixture',
    );
    await until(() => client.state.connected);
    check(
      store.value?.token == 'fixture-only',
      'paired token stored before sessions',
    );
    client.attach('one');
    await until(() => chunks.isNotEmpty);
    check(
      chunks.single.snapshot && chunks.single.data == 'hello',
      'attach snapshot',
    );
    client.sendInput('one', 'go\r');
    await until(() => received.any((f) => f['type'] == 'input'));
    check(
      received.lastWhere((f) => f['type'] == 'input')['data'] == 'go\r',
      'input preserves carriage return',
    );
    var tooLarge = false;
    try {
      client.sendInput('one', '\u00e9' * 40000);
    } on ArgumentError {
      tooLarge = true;
    }
    check(tooLarge, 'input limit measured in UTF-8 bytes');
    final part = jsonEncode({
      'type': 'output',
      'id': 'one',
      'seq': 6,
      'data': '!',
    });
    sockets.last.add(part);
    sockets.last.add(part);
    await until(() => chunks.length == 2);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    check(chunks.length == 2, 'duplicate output ignored');
    sockets.last.add(jsonEncode({'type': 'lagged'}));
    await until(() => chunks.length == 3);
    check(chunks.last.snapshot, 'lagged recovers via snapshot');
    await sockets.last.close();
    await until(() => received.any((f) => f['type'] == 'hello'));
    await until(() => chunks.length == 4);
    check(
      received.where((f) => f['type'] == 'input').length == 1,
      'reconnect never replays input',
    );
    check(
      !received.any((f) => f['type'] == 'resize'),
      'no automatic PTY resize',
    );
    rejectHello = true;
    await client.retryNow();
    await until(() => client.state.phase == ConnectionPhase.unpaired);
    check(
      store.value == null && client.state.error == 'token dicabut',
      'revocation clears token and requires pairing',
    );
  } finally {
    await output.cancel();
    await client.close();
    for (final socket in sockets) {
      await socket.close();
    }
    await server.close(force: true);
  }
}
