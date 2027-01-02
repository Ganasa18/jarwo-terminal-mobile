import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_list_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/log/log_rows.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/log/log_words.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/test_app.dart';
import 'helpers/work_pc.dart';

/// A PC whose log grows; [asked] names what the phone read.
class _Api extends DemoPipelineRepository {
  final _changes = StreamController<Json>.broadcast();
  final asked = <String>[];
  final more = <Json>[];

  @override
  Stream<Json> get events => _changes.stream;
  void emitChange() => _changes.add({'root': '/toko', 'name': 'billing-v2'});

  @override
  Future<List<BoardLog>> logs(String root) async {
    asked.add('all');
    final boards = await super.logs(root);
    return [
      for (final b in boards)
        BoardLog(root, b.name, [...b.lines, ...more.map(LogLine.fromJson)]),
    ];
  }

  @override
  Future<CardLog> cardLog(String root, String name, String id) {
    asked.add(id);
    return super.cardLog(root, name, id);
  }
}

LogLine _line(
  String what, [
  List<String> args = const [],
  Json more = const {},
]) => LogLine.fromJson({'what': what, 'args': args, ...more});

void main() {
  const id = InterfaceLanguage.indonesian, en = InterfaceLanguage.english;
  String say(InterfaceLanguage l, LogLine line) => logWords(l, line).$1;

  group('words', () {
    test('a kind is told in the language of the phone', () {
      final run = _line('run', ['claude@22.19', 'claude-sonnet-5-5', 'P1']);
      expect(say(id, run), 'worker mulai claude sonnet-5-5 P1');
      expect(say(en, run), 'worker started claude sonnet-5-5 P1');
      final approved = _line('approved', ['selesai'], {'phone': true});
      expect(say(id, approved), 'disetujui pemilik dari HP');
      expect(say(en, approved), 'approved by the owner from the phone');
      expect(
        say(en, _line('phone', ['minta revisi Alur'])),
        'changes asked for on the flow from the phone',
      );
      expect(
        say(en, _line('phone', ['lewati review UI'])),
        'UI review skipped from the phone',
      );
      // A reason the PC wrote in Indonesian is left out in English.
      final failed = _line('agent_failed', ['codex', 'kuota habis']);
      expect(say(id, failed), 'codex gagal: kuota habis');
      expect(say(en, failed), 'codex failed');
    });

    test('what the agents ran is short and technical', () {
      expect(say(id, _line('cmd', ['flutter test'])), r'$ flutter test');
      expect(
        say(id, _line('edit', ['lib/a.dart', '84', '12'])),
        'edit lib/a.dart +84 -12',
      );
      for (final (what, line, text) in [
        (
          'tests_ok',
          'test result: ok. 10 passed; 0 failed; 3 ignored',
          'tests passed 10/10',
        ),
        ('tests_ok', '00:19 +10: All tests passed!', 'tests passed 10/10'),
        ('tests_bad', '00:21 +8 -2: Some tests failed.', 'tests failed 2/10'),
        ('tests_bad', 'Tests: 1 failed, 4 passed', 'tests failed 1/5'),
      ]) {
        expect(say(en, _line(what, [line])), text);
      }
      expect(
        say(en, _line('used', ['worker', '2097000', '212400'])),
        'worker 34m57s, 212k tokens',
      );
    });

    test('a kind this phone does not know is still shown', () {
      expect(say(id, _line('baru', ['a', 'b'])), 'baru a b');
    });
  });

  group('rows', () {
    test('two blueprints are one log in the order things happened', () {
      Json at(int ms, String what) => {'at': ms, 'id': 'ISS-1', 'what': what};
      final day = DateTime(2026, 12, 29, 9).millisecondsSinceEpoch;
      final boards = [
        BoardLog.fromJson('/a', {
          'name': 'Kasir Merchant',
          'lines': [at(day, 'done'), at(day + 2000, 'retry')],
        }),
        BoardLog.fromJson('/b', {
          'name': 'Toko Online',
          'lines': [at(day + 1000, 'done')],
        }),
      ];
      final rows = logRows(
        id,
        boards,
        names: shortNames(boards.map((b) => (b.root, b.name))),
      );
      expect(rows.map((r) => '${r.time} ${r.board}'), [
        '09:00:00 kasir',
        '09:00:01 toko',
        '09:00:02 kasir',
      ]);
      expect(rows.first.plain, '09:00:00 kasir ISS-1 worker selesai');
      expect(startsDay(null, rows[0]), isTrue);
      expect(startsDay(rows[0], rows[1]), isFalse);
      expect(logDay(en, rows[0]), '--- 29 Dec ---');
    });

    test('names that begin alike stay apart', () {
      expect(shortNames([('/a', 'Toko Online'), ('/a', 'Toko Buku')]).values, [
        'toko-online',
        'toko-buku',
      ]);
    });

    test('a line from an older PC has local time and no date', () {
      final rows = logRows(id, [
        BoardLog('/a', 'Kasir', [
          _line('line', ['issue/ISS-1 digabung', '3602000']),
        ]),
      ]);
      final utc = DateTime.now().toUtc();
      expect(
        rows.single.at.isAtSameMomentAs(
          DateTime.utc(utc.year, utc.month, utc.day, 1, 0, 2),
        ),
        isTrue,
      );
      expect(rows.single.text, 'issue/ISS-1 digabung');
      expect(rows.single.tone, LogTone.good);
      expect(logDay(id, rows.single), '--- tanpa tanggal ---');
    });
  });

  group('screens', () {
    late WorkPc pc;
    late PipelineCubit pipeline;
    late _Api api;

    Future<void> show(
      WidgetTester tester,
      Widget home, {
      Locale locale = const Locale('id'),
    }) async {
      SharedPreferences.setMockInitialValues({});
      pc = WorkPc();
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      pc.emit(
        pc.state.copyWith(
          sessions: [
            TerminalSession.fromJson({
              'id': 'demo-w1',
              'agent': 'codex',
              'alive': true,
              'state': 'busy',
              'detail': r'$ flutter test',
              'started_ms': DateTime.now()
                  .subtract(const Duration(minutes: 12, seconds: 5))
                  .millisecondsSinceEpoch,
            }),
          ],
        ),
      );
      pipeline = PipelineCubit(api = _Api(), pc);
      addTearDown(() async {
        await pipeline.close();
        await pc.close();
      });
      tester.view
        // The test's font is twice as wide as a phone's.
        ..physicalSize = const Size(900, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pipeline.open('billing-v2');
      await tester.pumpWidget(
        testApp(
          terminal: pc,
          pipeline: pipeline,
          locale: locale,
          theme: appTheme(Brightness.light),
          home: home,
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder shown(String text) => find.textContaining(text, findRichText: true);

    testWidgets('the log lists everything, filters, and opens one task', (
      tester,
    ) async {
      await show(tester, const BlueprintListScreen(log: true));
      expect(shown('orchestrator mulai, 2 worker'), findsOneWidget);
      // An agent at work is under the newest line, with what it does now.
      expect(shown(r'BIL-14 $ flutter test'), findsOneWidget);
      expect(find.text(' 12m'), findsOneWidget);

      await tester.tap(find.text('Error'));
      await tester.pumpAndSettle();
      expect(shown('terblokir: Butuh tabel retry'), findsOneWidget);
      expect(shown('orchestrator mulai'), findsNothing);
      await tester.tap(find.text('Revisi'));
      await tester.pumpAndSettle();
      expect(shown('reviewer minta revisi 1/2'), findsOneWidget);

      await tester.tap(shown('reviewer minta revisi 1/2'));
      await tester.pumpAndSettle();
      expect(api.asked.last, 'BIL-12');
      expect(find.text('Tugas selesai 12, billing-v2'), findsOneWidget);
      expect(shown(r'$ flutter test test/report'), findsNWidgets(2));
      expect(shown('tes gagal 2/10'), findsOneWidget);
      expect(shown('worker 1h1m, 212k token'), findsOneWidget);
      expect(shown('BIL-17'), findsNothing);
      await tester.tap(find.text('BIL-12'));
      await tester.pumpAndSettle();
      expect(shown('BIL-12'), findsWidgets);
    });

    testWidgets('new lines are followed until the owner scrolls up', (
      tester,
    ) async {
      await show(tester, const BlueprintListScreen(log: true));
      final now = DateTime.now().millisecondsSinceEpoch;
      Future<void> say(String text) async {
        api.more.add({
          'at': now,
          'what': 'blocked',
          'args': [text],
        });
        api.emitChange();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
      }

      for (var i = 0; i < 40; i++) {
        api.more.add({
          'at': now,
          'what': 'blocked',
          'args': ['lama $i'],
        });
      }
      await say('baru satu');
      expect(shown('baru satu'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();
      await say('baru dua');
      await tester.tap(find.byTooltip('Ikuti baris baru'));
      await tester.pumpAndSettle();
      expect(shown('baru dua'), findsOneWidget);
    });

    testWidgets('the log is copied as text', (tester) async {
      String copied = '';
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData')
            copied = (call.arguments as Map)['text'] as String;
          return null;
        },
      );
      await show(
        tester,
        const BlueprintListScreen(log: true),
        locale: const Locale('en'),
      );
      await tester.tap(find.byTooltip('Copy'));
      await tester.pump();
      expect(
        copied.split('\n').first,
        endsWith('orchestrator started, 2 workers'),
      );
      expect(
        copied,
        contains('BIL-12 conflict dev/billing-v2: invoice.dart, report.dart'),
      );
    });

    testWidgets(
      'a blueprint shows if it runs, with the PC settings only to read',
      (tester) async {
        await show(
          tester,
          const BlueprintScreen(name: 'billing-v2'),
          locale: const Locale('en'),
        );
        expect(find.text('57% done'), findsOneWidget);
        expect(find.text('12 of 21 tasks'), findsOneWidget);
        expect(find.text('3 tasks, 1 stopped, 4 queued'), findsOneWidget);
        expect(
          find.text('PC settings: Dark factory, 2 workers, 2 reviewers'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.tune), findsNothing);
        // Reviews and documents stay one tap away.
        await tester.ensureVisible(find.text('Plan'));
        await tester.tap(find.text('Plan'));
        await tester.pumpAndSettle();
        expect(find.text('PRD review'), findsOneWidget);
        await tester.tapAt(const Offset(200, 40));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byTooltip('Pause'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Pause'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text('Stopped, 57% done'), findsOneWidget);
        expect(find.byTooltip('Run'), findsOneWidget);
        // The box with the last lines opens the log of this blueprint alone.
        await tester.ensureVisible(find.text('Log'));
        await tester.tap(find.text('Log'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Follow new lines'), findsOneWidget);
        expect(find.text('billing-v2'), findsOneWidget);
      },
    );

    testWidgets('the list says how each blueprint stands', (tester) async {
      await show(tester, const BlueprintListScreen());
      expect(find.text('Pertanyaan menunggu jawabanmu'), findsOneWidget);
      expect(find.text('Berjalan, 1 terblokir'), findsOneWidget);
      expect(find.text('12 dari 21'), findsOneWidget);
    });
  });
}
