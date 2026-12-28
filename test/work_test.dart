import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_app.dart';
import 'helpers/work_pc.dart';

/// The Work tab: what waits, the tasks, the tests.
void main() {
  late WorkPc pc;
  late PipelineCubit pipeline;

  Future<void> show(
    WidgetTester tester,
    WorkPc on, {
    Locale locale = const Locale('id'),
  }) async {
    SharedPreferences.setMockInitialValues({});
    pc = on;
    pipeline = PipelineCubit(DemoPipelineRepository(), pc);
    addTearDown(() async {
      await pipeline.close();
      await pc.close();
    });
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        terminal: pc,
        pipeline: pipeline,
        locale: locale,
        theme: appTheme(Brightness.dark),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(locale.languageCode == 'id' ? 'Pekerjaan' : 'Work'),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  WorkPc asking() {
    final pc = WorkPc();
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    pc.emit(
      pc.state.copyWith(
        sessions: [
          TerminalSession.fromJson({
            'id': 's1',
            'agent': 'codex',
            'cwd': '/toko',
            'alive': true,
            'status': 'ask',
          }),
        ],
        permissions: [
          AgentPermission.fromJson({
            'id': 's1',
            'permission_id': 'p1',
            'tool': 'shell',
            'command': 'npm run migrate',
            'options': ['allow', 'deny'],
            'deadline_ms':
                DateTime.now().millisecondsSinceEpoch + 60 * 60 * 1000,
          }),
        ],
      ),
    );
    return pc;
  }

  testWidgets('waiting lists each thing once, and its count is on the tab', (
    tester,
  ) async {
    await show(tester, asking());
    expect(find.text('npm run migrate'), findsOneWidget);
    expect(find.text('Tinjau'), findsOneWidget);
    // The asking session is that same permission, not a second row.
    expect(find.textContaining('menunggu jawabanmu'), findsNothing);
    expect(find.text('Interview · billing-v3 · toko-merchant'), findsOneWidget);
    final rows = find.byType(FilledButton).evaluate().length;
    expect(find.widgetWithText(Badge, '$rows'), findsOneWidget);
    expect(find.text('Menunggu  $rows'), findsOneWidget);
  });

  testWidgets('blocked tasks lead to the tasks of their blueprint', (
    tester,
  ) async {
    await show(tester, WorkPc());
    final blocked = find.ancestor(
      of: find.textContaining('butuh arahanmu'),
      matching: find.byType(InkWell),
    );
    await tap(tester, blocked.first);
    expect(find.textContaining('billing-v2 / '), findsOneWidget);
    expect(find.textContaining('12 dari'), findsOneWidget);
    await tap(tester, find.text('Jeda'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Jalankan'), findsOneWidget);
  });

  testWidgets('QA lists tests of every kind, and asks only when shown', (
    tester,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    Json run(String id, String title, String state, Json more) => {
      'id': id,
      'session': 's1',
      'title': title,
      'state': state,
      'auto': false,
      'started': now - 60000,
      'ended': now - 30000,
      'now': now,
      'steps': <Json>[],
      'screens': <Json>[],
      'defects': <Json>[],
      'brief': true,
      ...more,
    };
    final on = WorkPc()
      ..tests = {
        'items': [
          run('a', 'Uji pendaftaran', 'gagal', {
            'passed': 3,
            'failed': 1,
            'total': 4,
          }),
          run('b', 'Uji batas transaksi', 'lulus', {
            'passed': 4,
            'failed': 0,
            'total': 4,
          }),
          run('c', 'Uji menu', 'berjalan', {
            'auto': true,
            'brief': false,
            'ended': null,
            'passed': 1,
            'failed': 0,
            'total': 4,
            'steps': [
              {'name': 'Buka menu', 'kind': 'pass', 'detail': ''},
              {'name': 'Pesan', 'kind': 'now', 'detail': ''},
              {'name': 'Bayar', 'kind': 'wait', 'detail': ''},
              {'name': 'Struk', 'kind': 'wait', 'detail': ''},
            ],
          }),
        ],
        'chat': <Json>[],
        'cards': [
          {
            'blueprint': 'billing-v2',
            'id': 'BIL-02',
            'title': 'Tugas selesai 2',
            'status': 'selesai',
            'recordings': ['BIL-02-1798431300000.mp4'],
            'updated': 1798431300000,
          },
        ],
      };
    await show(tester, on);
    expect(pc.of('uji_runs'), isEmpty);
    await tester.tap(find.text('QA'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('1 dari 4 uji selesai'), findsOneWidget);
    expect(find.text('Pantau'), findsOneWidget);
    expect(find.text('Hasil uji'), findsOneWidget);
    expect(find.textContaining('1 dari 4 gagal'), findsOneWidget);
    expect(find.textContaining('4 lulus'), findsOneWidget);
    expect(find.text('Tugas selesai 2'), findsOneWidget);
    // Back on the tasks, the running test is no longer followed.
    await tester.tap(find.text('Tugas'));
    await tester.pumpAndSettle();
    final asked = pc.of('uji_runs').length;
    await tester.pump(const Duration(seconds: 5));
    expect(pc.of('uji_runs'), hasLength(asked));
  });

  testWidgets('QA without tests leads to the chat; an older PC says so', (
    tester,
  ) async {
    await show(tester, WorkPc(), locale: const Locale('en'));
    await tap(tester, find.text('QA'));
    expect(find.textContaining('No tests yet'), findsOneWidget);
    await tap(tester, find.text('Open chat'));
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await show(tester, WorkPc(capabilities: const {'pipeline_read_v1'}));
    await tap(tester, find.text('QA'));
    expect(find.textContaining('Perbarui Jarwo Terminal'), findsOneWidget);
  });
}
