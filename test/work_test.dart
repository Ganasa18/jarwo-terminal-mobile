import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/workspace.dart';
import 'package:jarwo_terminal_mobile/presentation/session/session_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/work/decision/decision_slider.dart';
import 'package:jarwo_terminal_mobile/presentation/work/decision/liquid.dart';
import 'package:jarwo_terminal_mobile/presentation/work/decision/reasons.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_row.dart';
import 'package:jarwo_terminal_mobile/presentation/work/work_item_screen.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_app.dart';
import 'helpers/work_pc.dart';

/// A PC that answers a decision when [gate] opens, or refuses it.
class _Api extends DemoPipelineRepository {
  _Api({super.roads});
  final sent = <(String, Json)>[];
  Completer<void>? gate = Completer<void>();
  String refusal = '';

  @override
  Future<ActionOutcome> act(PipelineAction action, String operationId) async {
    sent.add((action.type, action.params));
    await gate!.future;
    return refusal.isEmpty
        ? super.act(action, operationId)
        : ActionOutcome(OutcomeKind.failed, message: refusal);
  }
}

/// The Work tab: the inbox, a decision on its page, the lanes, the tests.
void main() {
  late WorkPc pc;
  late PipelineCubit pipeline;
  late _Api api;
  const review = 'Validasi nomor NPWP di form tagihan';

  /// The liquid never settles while it waves.
  Future<void> run(WidgetTester tester, int ms) async {
    for (var i = 0; i < ms; i += 20) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> show(
    WidgetTester tester,
    WorkPc on, {
    Locale locale = const Locale('id'),
    bool roads = true,
  }) async {
    SharedPreferences.setMockInitialValues({});
    pc = on;
    pipeline = PipelineCubit(api = _Api(roads: roads), pc);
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

  WorkPc asking({String command = 'npm run migrate'}) {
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
            'state': 'ask',
          }),
        ],
        permissions: [
          AgentPermission.fromJson({
            'id': 's1',
            'permission_id': 'p1',
            'tool': 'shell',
            'command': command,
            'options': ['allow', 'deny'],
            'deadline_ms':
                DateTime.now().millisecondsSinceEpoch + 60 * 60 * 1000,
          }),
        ],
      ),
    );
    return pc;
  }

  Future<TestGesture> grab(WidgetTester tester, double part) async {
    final knob = find.byKey(const Key('knob'));
    final way = (tester.getSize(find.byType(DecisionSlider)).width - 64) / 2;
    // A drag starts after the touch slop.
    final g = await tester.startGesture(tester.getCenter(knob));
    await g.moveBy(Offset(part.sign * 20, 0));
    await g.moveBy(Offset(part * way, 0));
    await tester.pump();
    return g;
  }

  /// The swipe to one end, and everything that follows it.
  Future<void> decide(WidgetTester tester, {required bool yes}) async {
    final g = await grab(tester, yes ? 1.1 : -1.1);
    await g.up();
    await run(tester, 5000);
  }

  testWidgets('the inbox lists each thing once, what needs you first', (
    tester,
  ) async {
    await show(tester, asking());
    final rows = tester.widgetList<WorkRow>(find.byType(WorkRow)).toList();
    expect(rows.first.item.title, 'npm run migrate');
    // The asking session is that same permission, not a second row.
    expect(rows.where((r) => r.item.sessions.contains('s1')), hasLength(1));
    final waiting = rows.takeWhile((r) => r.item.needsYou).length;
    expect(rows.skip(waiting).any((r) => r.item.needsYou), isFalse);
    expect(find.widgetWithText(Badge, '$waiting'), findsOneWidget);
    expect(find.text('Inbox  $waiting'), findsOneWidget);
    expect(find.text('Siap disetujui'), findsOneWidget);
    expect(find.text('Terblokir'), findsOneWidget);
  });

  testWidgets('a project or session narrows both views, not the badge', (
    tester,
  ) async {
    final on = asking();
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    on.emit(
      on.state.copyWith(
        workspaces: [
          ...on.state.workspaces,
          Workspace.fromJson({'name': 'gudang', 'path': '/gudang'}),
        ],
      ),
    );
    await show(tester, on);
    final badge = tester
        .widget<Text>(
          find.descendant(
            of: find.byType(Badge).first,
            matching: find.byType(Text),
          ),
        )
        .data!;
    await tester.tap(find.byTooltip('Pilih proyek atau sesi'));
    await tester.pumpAndSettle();
    expect(find.text('1 sesi aktif'), findsOneWidget);
    expect(find.text('Tidak ada sesi aktif'), findsOneWidget);
    await tester.tap(find.text('Sesi'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkRow), findsOneWidget);
    expect(find.text('npm run migrate'), findsOneWidget);
    await tester.tap(find.byTooltip('Pilih proyek atau sesi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('gudang'));
    await tester.pumpAndSettle();
    expect(find.text('npm run migrate'), findsNothing);
    expect(find.textContaining('gudang / '), findsOneWidget);
    expect(find.widgetWithText(Badge, badge), findsOneWidget);
  });

  testWidgets('a full swipe approves the task as it was shown', (tester) async {
    await show(tester, WorkPc());
    await tap(tester, find.text(review));
    expect(find.text('Tinjau, langkah 2 dari 3'), findsOneWidget);
    expect(find.text('Menunggu kamu'), findsOneWidget);
    // Let go early: nothing is decided.
    var g = await grab(tester, .7);
    await g.up();
    await run(tester, 800);
    expect(api.sent, isEmpty);
    g = await grab(tester, 1.1);
    await g.up();
    await run(tester, 300);
    final (type, params) = api.sent.single;
    expect(type, 'pipeline_card_move');
    expect(params['status'], 'selesai');
    expect(params['id'], 'BIL-13');
    expect(params['expected_updated'], greaterThan(0));
    expect(params, isNot(contains('expected_revision')));
    // One movement from the bottom edge to the top, then what the PC does.
    double level() =>
        (tester
                    .widget<CustomPaint>(find.byKey(const Key('decisionCover')))
                    .painter!
                as RisePainter)
            .level;
    var last = level();
    expect(last, inExclusiveRange(0, .5));
    for (var i = 0; i < 6; i++) {
      await run(tester, 60);
      expect(level(), greaterThan(last));
      last = level();
    }
    await run(tester, 400);
    expect(level(), 1);
    expect(find.text('Menyetujui'), findsOneWidget);
    // The page stays covered until the PC has answered.
    await run(tester, 6000);
    expect(find.byType(WorkItemScreen), findsOneWidget);
    api.gate!.complete();
    await run(tester, 5000);
    expect(find.byType(WorkItemScreen), findsNothing);
    expect(find.text('Disetujui'), findsOneWidget);
    expect(find.text('Siap disetujui'), findsNothing);
  });

  testWidgets('a PC without roads tells the raw story', (tester) async {
    await show(tester, WorkPc(), roads: false);
    await tap(tester, find.text(review));
    expect(find.text('Pipeline'), findsNothing);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Revisi: Nomor 15 digit masih ditolak'), findsOneWidget);
    expect(find.text('Revisi selesai'), findsOneWidget);
  });

  testWidgets('a swipe has one colour, never mixed with the one at rest', (
    tester,
  ) async {
    await show(tester, WorkPc());
    await tap(tester, find.text(review));
    Color? knob() =>
        (tester
                    .widget<Container>(
                      find.descendant(
                        of: find.byKey(const Key('knob')),
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as BoxDecoration)
            .color;
    for (final (side, color) in [(-1, AppColors.qa), (1, AppColors.done)]) {
      for (final part in [.15, .45, .7]) {
        final g = await grab(tester, side * part);
        expect(knob(), color, reason: '$side at $part');
        await g.up();
        await run(tester, 600);
      }
    }
    expect(api.sent, isEmpty);
  });

  testWidgets('a rejected task goes back with the reason', (tester) async {
    await show(tester, WorkPc());
    api.gate!.complete();
    await tap(tester, find.text(review));
    await decide(tester, yes: false);
    expect(find.text('Apa yang harus diperbaiki?'), findsOneWidget);
    await tester.tap(find.text('Kirim ke worker'));
    expect(api.sent, isEmpty);
    // Cancel plays it back to the slider.
    await tester.tap(find.text('Batal'));
    await run(tester, 1600);
    expect(find.byType(Reasons), findsNothing);
    await decide(tester, yes: false);
    await tester.tap(find.text('Hasilnya salah'));
    await tester.enterText(find.byType(TextField), 'Totalnya kurang');
    await run(tester, 300);
    await tester.tap(find.text('Kirim ke worker'));
    await run(tester, 3200);
    final (type, params) = api.sent.single;
    expect(type, 'pipeline_card_revise');
    expect(params['notes'], 'Hasilnya salah. Totalnya kurang');
    expect(find.byType(WorkItemScreen), findsNothing);
    expect(find.text('Revisi dikirim ke worker'), findsOneWidget);
  });

  testWidgets('a failed revision keeps the draft after the cover recedes', (
    tester,
  ) async {
    await show(tester, WorkPc());
    api
      ..gate!.complete()
      ..refusal = 'Data berubah di PC. Muat ulang lalu coba lagi.';
    await tap(tester, find.text(review));
    await decide(tester, yes: false);
    await tester.enterText(find.byType(TextField), 'Cek pembulatan');
    await run(tester, 300);
    await tester.tap(find.text('Kirim ke worker'));
    await run(tester, 700);
    expect(find.byKey(const Key('decisionCover')), findsOneWidget);
    await run(tester, 1500);
    expect(find.byKey(const Key('decisionCover')), findsNothing);
    expect(find.text('Cek pembulatan'), findsOneWidget);
  });

  testWidgets('a refusal of the PC lets the liquid down and says why', (
    tester,
  ) async {
    await show(tester, WorkPc(), locale: const Locale('en'));
    api
      ..gate!.complete()
      ..refusal = 'Data berubah di PC. Muat ulang lalu coba lagi.';
    await tap(tester, find.text(review));
    expect(find.text('You check it'), findsOneWidget);
    await decide(tester, yes: true);
    expect(find.byType(WorkItemScreen), findsOneWidget);
    expect(find.byKey(const Key('knob')).hitTestable(), findsOneWidget);
    expect(
      find.text('It changed on the PC. Read it again, then decide.'),
      findsOneWidget,
    );
    await run(tester, 5000);
  });

  testWidgets('a blocked task is tried again or gets a direction', (
    tester,
  ) async {
    await show(tester, WorkPc());
    api.gate!.complete();
    await tap(tester, find.text('Rekonsiliasi invoice ganda'));
    expect(find.text('Kenapa berhenti'), findsOneWidget);
    // Refused by the demo: what it waits for is not done.
    await decide(tester, yes: true);
    expect(api.sent.single.$2['status'], 'dikerjakan');
    expect(find.byType(WorkItemScreen), findsOneWidget);
    await run(tester, 5000);
    await decide(tester, yes: false);
    expect(find.text('Apa arahanmu?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Pakai tabel yang lama');
    await run(tester, 300);
    await tester.tap(find.text('Kirim ke worker'));
    await run(tester, 3200);
    expect(api.sent.last.$2['notes'], 'Pakai tabel yang lama');
    expect(find.byType(WorkItemScreen), findsNothing);
  });

  testWidgets('a permission is answered by the slider, a risky one twice', (
    tester,
  ) async {
    await show(tester, asking(command: 'git push origin main'));
    await tap(tester, find.text('git push origin main'));
    var g = await grab(tester, 1.1);
    await g.up();
    await run(tester, 600);
    expect(find.text('Izinkan perintah berisiko?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await run(tester, 900);
    expect(pc.of('permission_answer'), isEmpty);
    g = await grab(tester, -1.1);
    await g.up();
    await run(tester, 6000);
    expect(pc.of('permission_answer').single['decision'], 'deny');
    expect(find.byType(WorkItemScreen), findsNothing);
    expect(find.text('Ditolak'), findsOneWidget);
  });

  testWidgets('a chat opened from a task returns to it', (tester) async {
    final on = asking();
    await show(tester, on);
    await tap(tester, find.text('npm run migrate'));
    await tester.ensureVisible(find.text('Chat lengkap'));
    await run(tester, 200);
    await tester.tap(find.text('Chat lengkap'));
    await run(tester, 900);
    expect(find.byType(SessionScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await run(tester, 900);
    expect(find.byType(SessionScreen), findsNothing);
    expect(find.byType(WorkItemScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await run(tester, 1200);
    expect(find.byType(WorkItemScreen), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('tasks are the lanes of the board; one tap pauses and runs', (
    tester,
  ) async {
    await show(tester, WorkPc());
    api.gate!.complete();
    await tap(tester, find.text('Tugas'));
    expect(find.text('Berjalan'), findsOneWidget);
    expect(find.text('12 dari 21 selesai'), findsOneWidget);
    for (final lane in ['Backlog', 'Dikerjakan', 'Review']) {
      expect(find.text(lane), findsOneWidget);
    }
    // What waits its turn and what is finished are folded.
    expect(find.text('Tugas selesai 1'), findsNothing);
    expect(find.text('Pengingat jatuh tempo'), findsNothing);
    expect(find.textContaining('Butuh kamu'), findsWidgets);
    expect(find.textContaining('BIL-13'), findsOneWidget);
    await tap(tester, find.text('Backlog'));
    expect(find.text('Pengingat jatuh tempo'), findsOneWidget);
    // A task that waits names the code of what it waits for.
    expect(find.textContaining(RegExp(r'Menunggu BIL-\d+')), findsWidgets);
    expect(find.byIcon(Icons.schedule), findsWidgets);
    await tester.drag(find.text('Backlog'), const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jeda'));
    await run(tester, 1500);
    expect(api.sent.single.$2['run'], isFalse);
    expect(find.text('Berhenti'), findsOneWidget);
    // No sheet in between, and nothing about agents: the PC has its settings.
    await tester.tap(find.text('Jalankan'));
    await run(tester, 1500);
    expect(find.byType(BottomSheet), findsNothing);
    final sent = api.sent.last.$2;
    expect((sent['run'], sent['parallel']), (true, 0));
    expect(sent.containsKey('agent'), isFalse);
    expect(find.text('Berjalan'), findsOneWidget);
  });

  Future<void> tests(WidgetTester tester, {bool english = false}) async {
    await tap(tester, find.text(english ? 'Tasks' : 'Tugas'));
    await tap(
      tester,
      find.byTooltip(english ? 'More options' : 'Pilihan lain'),
    );
    await tester.tap(find.text(english ? 'All tests' : 'Semua uji'));
    await run(tester, 600);
  }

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
    await tests(tester);
    expect(find.text('1 dari 4 uji selesai'), findsOneWidget);
    expect(find.text('Pantau'), findsOneWidget);
    expect(find.text('Hasil uji'), findsOneWidget);
    expect(find.textContaining('1 dari 4 gagal'), findsOneWidget);
    expect(find.textContaining('4 lulus'), findsOneWidget);
    expect(find.text('Tugas selesai 2'), findsOneWidget);
    // With the page closed, the running test is no longer followed.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final asked = pc.of('uji_runs').length;
    await tester.pump(const Duration(seconds: 5));
    expect(pc.of('uji_runs'), hasLength(asked));
  });

  testWidgets('QA without tests leads to the chat; an older PC says so', (
    tester,
  ) async {
    await show(tester, WorkPc(), locale: const Locale('en'));
    await tests(tester, english: true);
    expect(find.textContaining('No tests yet'), findsOneWidget);
    await tap(tester, find.text('Open chat'));
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await show(tester, WorkPc(capabilities: const {'pipeline_read_v1'}));
    await tests(tester);
    expect(find.textContaining('Perbarui Jarwo Terminal'), findsOneWidget);
  });
}
