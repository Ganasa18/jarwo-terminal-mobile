import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/workspace.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_view.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/stage_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/session_screen.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/road_api.dart';
import 'helpers/test_app.dart';
import 'helpers/work_pc.dart';

/// How far a task is: its road, entered from its page, and the steps of a
/// station once that is entered.
void main() {
  late WorkPc pc;
  late PipelineCubit pipeline;

  Future<void> show(
    WidgetTester tester,
    RoadApi api, {
    Widget? home,
    bool still = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    pc = WorkPc();
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    pc.emit(
      pc.state.copyWith(
        workspaces: [
          Workspace.fromJson({'name': 'kasir-merchant', 'path': '/kasir'}),
        ],
        sessions: [
          TerminalSession.fromJson({
            'id': 'w1',
            'agent': 'claude',
            'cwd': '/kasir',
            'alive': true,
            'state': 'busy',
          }),
        ],
      ),
    );
    pipeline = PipelineCubit(api, pc);
    addTearDown(() async {
      await pipeline.close();
      await pc.close();
    });
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pipeline.open(RoadApi.name);
    await tester.pumpWidget(
      testApp(
        terminal: pc,
        pipeline: pipeline,
        locale:
            (api.en ? InterfaceLanguage.english : InterfaceLanguage.indonesian)
                .locale,
        theme: appTheme(Brightness.dark),
        home: home,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  const road = RoadScreen(root: '/kasir', name: RoadApi.name, id: 'ISS-013');

  testWidgets('a package is one task, and its page leads to its road', (
    tester,
  ) async {
    await show(tester, RoadApi());
    await tap(tester, find.text('Pekerjaan'));
    await tap(tester, find.text('Tugas'));
    expect(find.text('Pembayaran'), findsOneWidget);
    expect(find.text('Bayar dengan QRIS'), findsNothing);
    expect(find.textContaining('4 issue'), findsOneWidget);
    await tap(tester, find.text('Backlog'));
    expect(find.textContaining('Menunggu Pembayaran'), findsOneWidget);

    await tap(tester, find.text('Pembayaran'));
    expect(find.text('Gabungan 4 issue'), findsOneWidget);
    expect(find.text('Dikerjakan, langkah 2 dari 5'), findsOneWidget);
    expect(find.text('Worker, 18 menit'), findsOneWidget);
    expect(find.text('Riwayat'), findsNothing);

    await tap(tester, find.text('Pipeline'));
    expect(find.text('4 langkah lagi ke Tinjau'), findsOneWidget);
    for (final name in ['Antre', 'Dikerjakan', 'Tinjau', 'QA', 'Selesai']) {
      expect(find.text(name), findsOneWidget);
    }
    // The steps only show once a station is entered.
    expect(find.text('Refund sebagian'), findsNothing);
    await tap(tester, find.text('Dikerjakan'));
    expect(find.text('Refund sebagian'), findsOneWidget);
    expect(find.text('Selesai, 21 menit'), findsOneWidget);
    expect(find.text('Sedang dikerjakan, 18 menit'), findsOneWidget);
    await tester.tap(find.text('Buka chat worker'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(SessionScreen), findsOneWidget);
  });

  /// How far the colour has come, in stations.
  double reached(WidgetTester tester) {
    final paint = tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(RoadView),
            matching: find.byType(CustomPaint),
          ),
        )
        .first;
    // ignore: avoid_dynamic_calls
    return ((paint.painter! as dynamic).line as Animation<double>).value;
  }

  testWidgets('the road is drawn once when it opens, then only moves on', (
    tester,
  ) async {
    final api = RoadApi(stand: Stand.revised);
    await show(tester, api);
    await tap(tester, find.text('Pekerjaan'));
    await tap(tester, find.text('Pembayaran').first);
    await tester.tap(find.text('Pipeline'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(reached(tester), lessThan(.1));
    await tester.pump(const Duration(milliseconds: 450));
    expect(reached(tester), inExclusiveRange(.2, .9));
    await tester.pumpAndSettle();
    expect(reached(tester), 1);

    await tap(tester, find.text('Dikerjakan'));
    expect(find.byType(StageScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(reached(tester), 1);
    await tester.pumpAndSettle();

    api.move(Stand.review);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 40 && reached(tester) == 1; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(reached(tester), inExclusiveRange(1, 2));
    await tester.pumpAndSettle();
    expect(reached(tester), 2);
    expect(find.text('3 langkah lagi ke Selesai'), findsOneWidget);
  });

  testWidgets('with reduced motion the road is simply there', (tester) async {
    await show(tester, RoadApi(), home: road, still: true);
    expect(reached(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a revision has the steps that were asked for', (tester) async {
    await show(tester, RoadApi(stand: Stand.revised, en: true), home: road);
    expect(find.text('2 more steps to Review'), findsOneWidget);
    await tap(tester, find.text('In progress'));
    expect(find.text('Revision 2, 2 more steps to Review'), findsOneWidget);
    expect(find.text('Asked by you, being worked on, 4 min'), findsOneWidget);
    expect(find.text('5 steps, 2 of 5 criteria'), findsOneWidget);
    await tap(tester, find.text('Revision 1'));
    expect(find.text('From the reviewer'), findsOneWidget);
    expect(find.text('2 steps, 4 of 5 criteria'), findsOneWidget);
    expect(find.text('Before'), findsNothing);
  });

  testWidgets('a stop says where and why, and the slider is there', (
    tester,
  ) async {
    await show(tester, RoadApi(stand: Stand.stopped));
    await tap(tester, find.text('Pekerjaan'));
    await tap(tester, find.text('Pembayaran').first);
    expect(find.text('Berhenti di Tinjau, langkah 1 dari 4'), findsOneWidget);
    expect(find.text('Kenapa berhenti'), findsOneWidget);
    expect(find.text('Sekarang'), findsNothing);
    expect(find.text('Coba lagi'), findsOneWidget);
    await tap(tester, find.text('Pipeline'));
    expect(find.text('Berhenti di langkah 1 dari 4'), findsOneWidget);
  });

  testWidgets('the details show what was changed, and by whom', (tester) async {
    await show(tester, RoadApi(stand: Stand.revised));
    await tap(tester, find.text('Pekerjaan'));
    await tap(tester, find.text('Pembayaran').first);
    await tap(tester, find.text('Detail tugas'));
    // Each issue of a package has its own.
    await tap(tester, find.text('Bayar dengan QRIS').last);
    expect(find.text('Berubah sampai revisi 2'), findsOneWidget);
    expect(find.text('Diubah kamu di revisi 2'), findsOneWidget);
    expect(find.text('Dari reviewer di revisi 1'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.text('Kode QRIS berlaku 15 menit.'))
          .style!
          .decoration,
      TextDecoration.lineThrough,
    );
    // Nobody says yet that they are met.
    expect(find.byIcon(Icons.check_circle_outline), findsNothing);
    await tap(tester, find.text('Isi awal dari generator'));
    expect(find.text('Kode QRIS berlaku 15 menit.'), findsNWidgets(2));
  });

  testWidgets('a blueprint is the same road, with its tasks counted', (
    tester,
  ) async {
    await show(
      tester,
      RoadApi(),
      home: const BlueprintScreen(name: RoadApi.name),
    );
    expect(find.text('42% selesai'), findsOneWidget);
    expect(find.text('1 tugas, 2 antre'), findsOneWidget);
    expect(find.text('3 dari 7 tugas'), findsOneWidget);
    expect(find.text('Kosong'), findsOneWidget);
    expect(find.byTooltip('Jeda'), findsOneWidget);
  });
}
