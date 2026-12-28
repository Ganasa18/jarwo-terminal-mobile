import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/presentation/session/permission_screen.dart';

class _None implements CredentialRepository {
  @override
  Future<SavedPc?> read() async => null;
  @override
  Future<void> save(SavedPc value) async {}
  @override
  Future<void> clear() async {}
}

class _Pc extends TerminalCubit {
  _Pc(String command) : super(_None()) {
    emit(
      state.copyWith(
        phase: ConnectionPhase.connected,
        capabilities: const {'permissions'},
        sessions: [
          TerminalSession.fromJson({
            'id': 's1',
            'agent': 'claude',
            'workspace': 'jarwo-mobile',
            'alive': true,
            'state': 'ask',
          }),
        ],
        permissions: [
          AgentPermission.fromJson({
            'id': 's1',
            'permission_id': 'p1',
            'tool': 'Bash',
            'command': command,
            'cwd': r'C:\work\jarwo-mobile',
            'deadline_ms':
                DateTime.now().millisecondsSinceEpoch + 5 * 60 * 1000,
            'options': ['allow', 'deny'],
          }),
        ],
        error: null,
      ),
    );
  }

  final answers = <Json>[];

  @override
  void send(Json frame) {}

  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    expect(type, 'permission_answer');
    answers.add(params);
    return {'accepted': true};
  }
}

Future<_Pc> _show(WidgetTester tester, String command) async {
  final pc = _Pc(command);
  addTearDown(pc.close);
  await tester.pumpWidget(
    BlocProvider<TerminalCubit>.value(
      value: pc,
      child: const MaterialApp(
        home: PermissionScreen(sessionId: 's1', permissionId: 'p1'),
      ),
    ),
  );
  await tester.pump();
  return pc;
}

void main() {
  testWidgets('an ordinary command is allowed once with one tap', (
    tester,
  ) async {
    final pc = await _show(tester, 'git apply banner.patch');
    expect(find.text('git apply banner.patch'), findsOneWidget);
    expect(find.text('Hanya permintaan ini'), findsOneWidget);
    await tester.tap(find.text('Izinkan sekali'));
    await tester.pump();
    expect(pc.answers, [
      {'id': 's1', 'permission_id': 'p1', 'decision': 'allow'},
    ]);
    await tester.pump();
    expect(find.text('Diizinkan.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a risky command asks again and cancelling sends nothing', (
    tester,
  ) async {
    final pc = await _show(tester, 'git push --force origin main');
    await tester.tap(find.text('Izinkan sekali'));
    await tester.pumpAndSettle();
    expect(find.text('Izinkan perintah berisiko?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(pc.answers, isEmpty);
    await tester.tap(find.text('Izinkan sekali'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, izinkan'));
    await tester.pump();
    expect(pc.answers.single['decision'], 'allow');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('deny needs no second confirmation', (tester) async {
    final pc = await _show(tester, 'rm -rf build');
    await tester.tap(find.text('Tolak'));
    await tester.pump();
    expect(pc.answers.single['decision'], 'deny');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
