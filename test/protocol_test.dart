import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/conpty.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/pairing_code.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_chunk.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/serial_credential_repository.dart';
import 'package:test/test.dart';

class MemoryCredentials implements CredentialRepository {
  SavedPc? saved;
  @override
  Future<SavedPc?> read() async => saved;
  @override
  Future<void> save(SavedPc value) async => saved = value;
  @override
  Future<void> clear() async => saved = null;
}

class DelayedCredentials extends MemoryCredentials {
  final started = Completer<void>();
  final release = Completer<void>();
  @override
  Future<void> save(SavedPc value) async {
    started.complete();
    await release.future;
    await super.save(value);
  }
}

Future<void> until(bool Function() condition) async {
  for (var i = 0; i < 150; i++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Timed out waiting for protocol state');
}

void main() {
  test('forget cannot be overtaken by a delayed secure token write', () async {
    final memory = DelayedCredentials();
    final store = SerialCredentialRepository(memory);
    final saving = store.save(
      const SavedPc(url: 'wss://pc.ts.net/', token: 'test'),
    );
    await memory.started.future;
    final forgetting = store.clear();
    memory.release.complete();
    await saving;
    await forgetting;
    expect(memory.saved, isNull);
  });
  test('ConPTY row count is read from its first paint and cursor moves', () {
    final firstPaint = '${'\x1b[K\r\n' * 52}\x1b[K\x1b[H';
    expect(conptyRows(firstPaint), 53);
    expect(conptyRows('\x1b[12;300Hx\x1b[40;1H'), 40);
    expect(conptyRows('plain output\r\n'), isNull);
  });
  test('pairing QR accepts Buddy only and rejects insecure remote URLs', () {
    final qr = PairingCode.fromQr(
      jsonEncode({
        'app': 'jarwo-terminal',
        'url': 'wss://owner.tailnet.ts.net/',
        'code': '12345678',
      }),
    );
    expect(qr.url.host, 'owner.tailnet.ts.net');
    expect(
      () => PairingCode.parse('ws://owner.tailnet.ts.net', '12345678'),
      throwsFormatException,
    );
    expect(() => PairingCode.fromQr('{"app":"other"}'), throwsFormatException);
    expect(
      () => PairingCode.parse('wss://user:pass@host/', '12345678'),
      throwsFormatException,
    );
    expect(
      () => PairingCode.parse('wss://host/?token=secret', '12345678'),
      throwsFormatException,
    );
  });

  group('real WebSocket protocol', () {
    late HttpServer server;
    late TerminalCubit client;
    late MemoryCredentials credentials;
    final received = <Map<String, dynamic>>[];
    final sockets = <WebSocket>[];
    late String url;
    var reject = false;

    setUp(() async {
      received.clear();
      sockets.clear();
      reject = false;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      url = 'ws://127.0.0.1:${server.port}/';
      server.listen((request) async {
        final socket = await WebSocketTransformer.upgrade(request);
        sockets.add(socket);
        void reply(String data) {
          try {
            socket.add(data);
          } on StateError catch (error) {
            // A peer may close its sink before readyState reflects the close.
            // Production send errors end the server loop; the fixture likewise
            // drops a reply once its transport is gone.
            if (error.message != 'StreamSink is closed') rethrow;
          }
        }

        socket.listen((Object? raw) {
          if (socket.readyState != WebSocket.open) return;
          final frame = jsonDecode(raw! as String) as Map<String, dynamic>;
          received.add(frame);
          switch (frame['type']) {
            case 'pair':
              reply(jsonEncode({'type': 'paired', 'token': 'fixture-token'}));
              reply(
                jsonEncode({
                  'type': 'sessions',
                  'pc': 'TEST-PC',
                  'device': 'test',
                  'sessions': <Object>[],
                  'workspaces': <Object>[],
                  'capabilities': ['rpc', 'summary', 'upload', 'keys'],
                }),
              );
            case 'hello':
              reply(
                jsonEncode(
                  reject
                      ? {'type': 'error', 'message': 'token dicabut'}
                      : {
                          'type': 'sessions',
                          'pc': 'TEST-PC',
                          'sessions': <Object>[],
                          'workspaces': <Object>[],
                          'capabilities': ['rpc', 'summary', 'upload', 'keys'],
                        },
                ),
              );
            case 'attach':
              reply(
                jsonEncode({
                  'type': 'snapshot',
                  'id': frame['id'],
                  'seq': 5,
                  'data': 'hello',
                }),
              );
            case 'agents':
              reply(
                jsonEncode({
                  'type': 'agents',
                  'agents': [
                    {
                      'id': 'custom',
                      'name': 'Custom CLI',
                      'found': true,
                      'enabled': true,
                    },
                    {'id': 'disabled', 'found': true, 'enabled': false},
                    {'id': 'missing', 'found': false, 'enabled': true},
                  ],
                }),
              );
            case 'summary':
              reply(
                jsonEncode({
                  'type': 'summary',
                  'id': frame['id'],
                  'request_id': frame['request_id'],
                  'markdown': 'Summary ${frame['id']}',
                }),
              );
            case 'upload':
              reply(
                jsonEncode({
                  'type': 'upload',
                  'request_id': frame['request_id'],
                  'path': r'C:\project\.jarwo\attachments\phone.png',
                }),
              );
            case 'unsupported':
              reply(
                jsonEncode({
                  'type': 'error',
                  'request_id': frame['request_id'],
                  'message': 'tidak dikenal: unsupported',
                }),
              );
          }
        });
      });
      credentials = MemoryCredentials();
      client = TerminalCubit(
        credentials,
        retryDelay: const Duration(milliseconds: 20),
      );
    });

    tearDown(() async {
      await client.close();
      for (final socket in sockets) {
        await socket.close();
      }
      await server.close(force: true);
    });

    test(
      'pair saves credentials; attach delivers snapshot and input uses CR',
      () async {
        await client.pair(PairingCode.parse(url, '12345678'), 'test');
        await until(() => client.state.connected);
        expect(credentials.saved?.token, 'fixture-token');
        final output = <TerminalChunk>[];
        final sub = client.output.listen(output.add);
        client.attach('s1');
        await until(() => output.isNotEmpty);
        expect(output.single.snapshot, isTrue);
        expect(output.single.data, 'hello');
        client.sendInput('s1', 'jalan\r');
        await until(() => received.any((f) => f['type'] == 'input'));
        expect(
          received.lastWhere((f) => f['type'] == 'input')['data'],
          'jalan\r',
        );
        client.sendKeys('s1', ['/', 'm', 'o', 'd', 'e', 'l', '\r']);
        await until(() => received.any((f) => f['type'] == 'keys'));
        expect(received.lastWhere((f) => f['type'] == 'keys')['keys'], [
          '/',
          'm',
          'o',
          'd',
          'e',
          'l',
          '\r',
        ]);
        expect(received.any((f) => f['type'] == 'resize'), isFalse);
        expect(() => client.sendInput('s1', 'é' * 40000), throwsArgumentError);
        expect(
          () => client.sendKeys('s1', List.filled(65, 'x')),
          throwsArgumentError,
        );
        await sub.cancel();
      },
    );

    test(
      'a burst of session changes rebuilds a few times, keeps the last',
      () async {
        await client.pair(PairingCode.parse(url, '12345678'), 'test');
        await until(() => client.state.connected);
        var emits = 0;
        final sub = client.stream.listen((_) => emits++);
        for (var i = 1; i <= 40; i++) {
          sockets.first.add(
            jsonEncode({
              'type': 'session',
              'session': {
                'id': 's1',
                'alive': true,
                'state': 'busy',
                'detail': 'langkah $i',
                'started_ms': 1,
              },
            }),
          );
        }
        await until(() => client.state.session('s1')?.detail == 'langkah 40');
        await Future<void>.delayed(TerminalCubit.sessionThrottle * 2);
        expect(client.state.sessions.where((s) => s.id == 's1'), hasLength(1));
        expect(emits, lessThan(10));
        await sub.cancel();
      },
    );

    test(
      'reconnect authenticates and reattaches without replaying input',
      () async {
        await client.pair(PairingCode.parse(url, '12345678'), 'test');
        await until(() => client.state.connected);
        client.attach('s1');
        client.sendInput('s1', 'once');
        await until(() => received.any((f) => f['type'] == 'input'));
        await sockets.first.close();
        await until(() => received.any((f) => f['type'] == 'hello'));
        await until(
          () => received.where((f) => f['type'] == 'attach').length == 2,
        );
        expect(received.where((f) => f['type'] == 'input').length, 1);
      },
    );

    test('revoked token clears storage and returns to pairing', () async {
      credentials.saved = SavedPc(url: url, token: 'revoked');
      reject = true;
      await client.restore();
      await until(() => client.state.phase == ConnectionPhase.unpaired);
      expect(credentials.saved, isNull);
      expect(client.state.error, 'token dicabut');
    });

    test('duplicate output ignored; lagged requests new snapshot', () async {
      await client.pair(PairingCode.parse(url, '12345678'), 'test');
      await until(() => client.state.connected);
      final chunks = <TerminalChunk>[];
      final sub = client.output.listen(chunks.add);
      client.attach('s1');
      await until(() => chunks.isNotEmpty);
      final frame = jsonEncode({
        'type': 'output',
        'id': 's1',
        'seq': 6,
        'data': '!',
      });
      sockets.last.add(frame);
      sockets.last.add(frame);
      await until(() => chunks.length == 2);
      sockets.last.add(jsonEncode({'type': 'lagged'}));
      await until(() => chunks.length == 3);
      expect(chunks.where((c) => !c.snapshot).length, 1);
      await sub.cancel();
    });

    test(
      'unknown enabled CLI appears and missing or disabled profiles stay hidden',
      () async {
        await client.pair(PairingCode.parse(url, '12345678'), 'test');
        await until(() => client.state.agents.isNotEmpty);
        expect(client.state.agents.map((a) => a.id), ['custom']);
      },
    );

    test(
      'RPC responses correlate to their requests and surface server errors',
      () async {
        await client.pair(PairingCode.parse(url, '12345678'), 'test');
        await until(() => client.state.connected);
        final results = await Future.wait([
          client.request('summary', {'id': 'one'}),
          client.request('summary', {'id': 'two'}),
        ]);
        expect(results[0]['markdown'], 'Summary one');
        expect(results[1]['markdown'], 'Summary two');
        final upload = await client.request('upload', {
          'id': 'one',
          'name': 'phone.png',
          'mime': 'image/png',
          'data': 'cG5n',
        });
        expect(upload['path'], endsWith(r'phone.png'));
        expect(client.state.capabilities, contains('upload'));
        await expectLater(client.request('unsupported'), throwsStateError);
        expect(client.state.error, 'tidak dikenal: unsupported');
      },
    );

    test(
      'a sequence gap restores a snapshot instead of appending missing output',
      () async {
        await client.pair(PairingCode.parse(url, '12345678'), 'test');
        await until(() => client.state.connected);
        final chunks = <TerminalChunk>[];
        final sub = client.output.listen(chunks.add);
        client.attach('s1');
        await until(() => chunks.isNotEmpty);
        sockets.last.add(
          jsonEncode({'type': 'output', 'id': 's1', 'seq': 10, 'data': '!'}),
        );
        await until(() => chunks.length == 2);
        expect(chunks.every((chunk) => chunk.snapshot), isTrue);
        await sub.cancel();
      },
    );

    test('live hook activity is deduplicated by event identity', () async {
      await client.pair(PairingCode.parse(url, '12345678'), 'test');
      await until(() => client.state.connected);
      final events = <Json>[];
      final subscription = client.activity.listen(events.add);
      final frame = jsonEncode({
        'type': 'session_event',
        'event_id': 'e1',
        'id': 's1',
        'kind': 'error',
        'text': 'Tool failed',
      });
      sockets.last.add(frame);
      sockets.last.add(frame);
      sockets.last.add(
        jsonEncode({
          'type': 'session_event',
          'event_id': 'e2',
          'id': 's1',
          'kind': 'done',
          'text': 'Turn finished',
        }),
      );
      await until(() => events.length == 2);
      expect(events.map((e) => e['kind']), ['error', 'done']);
      await subscription.cancel();
    });

    test('lagged broadcast reconciles hook and session snapshots', () async {
      await client.pair(PairingCode.parse(url, '12345678'), 'test');
      await until(() => client.state.connected);
      sockets.last.add(
        jsonEncode({
          'type': 'sessions',
          'capabilities': ['permissions'],
          'sessions': <Object>[],
          'permissions': <Object>[],
        }),
      );
      await until(() => client.state.capabilities.contains('permissions'));
      sockets.last.add(jsonEncode({'type': 'lagged'}));
      await until(() => received.any((f) => f['type'] == 'permissions'));
      expect(received.any((f) => f['type'] == 'sessions'), isTrue);
    });

    test('disconnected hook answer is not replayed after reconnect', () async {
      await client.pair(PairingCode.parse(url, '12345678'), 'test');
      await until(() => client.state.connected);
      sockets.last.add(
        jsonEncode({
          'type': 'sessions',
          'capabilities': ['permissions'],
          'sessions': <Object>[],
          'permissions': [
            {
              'id': 's1',
              'permission_id': 'pending',
              'tool': 'Bash',
              'options': ['allow', 'deny'],
              'deadline_ms': DateTime.now().millisecondsSinceEpoch + 60000,
            },
          ],
        }),
      );
      await until(() => client.state.permissions.isNotEmpty);
      final answer = client.answerPermission(
        client.state.permissions.single,
        'allow',
      );
      final failure = expectLater(answer, throwsStateError);
      await until(() => received.any((f) => f['type'] == 'permission_answer'));
      await sockets.last.close();
      await failure;
      await until(() => received.any((f) => f['type'] == 'hello'));
      await until(() => client.state.connected);
      expect(client.state.permissions, isEmpty);
      expect(
        received.where((f) => f['type'] == 'permission_answer'),
        hasLength(1),
      );
    });

    test(
      'expired or replaced hook identities never submit a decision',
      () async {
        await client.pair(PairingCode.parse(url, '12345678'), 'test');
        await until(() => client.state.connected);
        sockets.last.add(
          jsonEncode({
            'type': 'sessions',
            'capabilities': ['permissions'],
            'sessions': <Object>[],
            'permissions': [
              {
                'id': 's1',
                'permission_id': 'old',
                'tool': 'Bash',
                'options': ['allow', 'deny'],
                'deadline_ms': 1,
              },
            ],
          }),
        );
        await until(() => client.state.permissions.isNotEmpty);
        final old = client.state.permissions.single;
        await expectLater(
          client.answerPermission(old, 'allow'),
          throwsStateError,
        );
        sockets.last.add(
          jsonEncode({
            'type': 'permissions',
            'permissions': [
              {
                'id': 's1',
                'permission_id': 'new',
                'tool': 'Bash',
                'options': ['allow', 'deny'],
                'deadline_ms': DateTime.now().millisecondsSinceEpoch + 60000,
              },
            ],
          }),
        );
        await until(
          () => client.state.permissions.single.permissionId == 'new',
        );
        await expectLater(
          client.answerPermission(old, 'allow'),
          throwsStateError,
        );
        expect(
          received.where((f) => f['type'] == 'permission_answer'),
          isEmpty,
        );
      },
    );

    test('offline keystrokes are rejected rather than buffered', () async {
      await client.pair(PairingCode.parse(url, '12345678'), 'test');
      await until(() => client.state.connected);
      await client.forget();
      expect(() => client.sendInput('s1', 'do not replay'), throwsStateError);
      expect(received.where((f) => f['type'] == 'input'), isEmpty);
    });

    test(
      'hook approval requires current identity and only sends once',
      () async {
        await client.pair(PairingCode.parse(url, '12345678'), 'test');
        await until(() => client.state.connected);
        sockets.last.add(
          jsonEncode({
            'type': 'sessions',
            'capabilities': ['permissions'],
            'sessions': <Object>[],
            'permissions': [
              {
                'id': 's1',
                'permission_id': 'p1',
                'tool': 'Bash',
                'options': ['allow', 'deny'],
                'deadline_ms': DateTime.now().millisecondsSinceEpoch + 60000,
              },
            ],
          }),
        );
        await until(() => client.state.permissions.isNotEmpty);
        final permission = client.state.permissions.single;
        final answering = client.answerPermission(permission, 'allow');
        await expectLater(
          client.answerPermission(permission, 'deny'),
          throwsStateError,
        );
        await until(
          () => received.any((f) => f['type'] == 'permission_answer'),
        );
        final answer = received.lastWhere(
          (f) => f['type'] == 'permission_answer',
        );
        expect(answer['permission_id'], 'p1');
        expect(answer['id'], 's1');
        sockets.last.add(
          jsonEncode({
            'type': 'permission_answer',
            'request_id': answer['request_id'],
            'id': 's1',
            'permission_id': 'p1',
            'accepted': true,
          }),
        );
        await answering;
        expect(client.state.permissions, isEmpty);
        await expectLater(
          client.answerPermission(permission, 'allow'),
          throwsStateError,
        );
        expect(received.where((f) => f['type'] == 'input'), isEmpty);
      },
    );
  });
}
