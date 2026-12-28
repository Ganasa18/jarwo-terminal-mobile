import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_sheets.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_feed.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';

import 'helpers/test_app.dart';

class _Store extends Fake implements CredentialRepository {}

class _Pc extends TerminalCubit {
  _Pc() : super(_Store()) {
    emit(
      state.copyWith(
        phase: ConnectionPhase.connected,
        capabilities: const {'qa_chat_v1'},
        error: null,
      ),
    );
  }
  final requests = <Json>[];
  final calls = <String>[];
  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    calls.add(type);
    requests.add(params);
    if (type == 'pipeline_qa_media' || type == 'qa_media') {
      return {'data': '', 'size': 0, 'kind': 'screen', 'offset': 0};
    }
    return {
      'items': [
        {
          'id': 'r',
          'parent': 'p',
          'title': 'Checkout',
          'version': 2,
          'status': 'failed',
          'started': DateTime.now().millisecondsSinceEpoch - 150000,
          'ended': DateTime.now().millisecondsSinceEpoch,
          'video': true,
          'cases': [
            {
              'status': 'failed',
              'label': 'HEMAT10',
              'expected': '135',
              'actual': '150',
              'at_ms': 138000,
            },
          ],
        },
        {'id': 'r', 'parent': 'p', 'version': 1, 'status': 'running'},
        {'id': 'other', 'parent': 'elsewhere', 'version': 1},
      ],
    };
  }
}

void main() {
  testWidgets('A partial failure cannot play a screen as a video', (
    tester,
  ) async {
    final pc = _Pc();
    final feed = QaFeed(pc, 'p', () {});
    addTearDown(pc.close);
    addTearDown(feed.dispose);
    await tester.pump();
    final run = feed.runs['r']!;
    feed.merge({
      ...run,
      'status': 'running',
      'version': 3,
      'ended': 0,
      'video': false,
    });
    await tester.pumpWidget(
      testApp(
        home: Scaffold(
          body: feed.card(feed.items([]).single, 'D:/Toko', (_) {}),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Pantau pengujian'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Putar dari 02:18'), findsNothing);
    expect(pc.requests.last, {
      'id': 'p',
      'run': 'r',
      'kind': 'screen',
      'offset': 0,
    });
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Pipeline follows the tester then keeps the saved recording', (
    tester,
  ) async {
    final pc = _Pc();
    addTearDown(pc.close);
    const path = '.jarwo/qa/recordings/ISS-001-123.mp4';
    Future<void> show(Json data, {bool legacy = false}) async {
      final card = PipelineCard.fromJson({'id': 'ISS-001', ...data});
      expect(card.hasQaEvidence, isTrue);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: QaMonitor(
                card: card,
                root: 'D:/Toko',
                name: 'cart',
                online: true,
                client: legacy ? null : pc,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
    }

    await show({'status': 'qa', 'hold_until': 4102444800000});
    expect(find.text('QA ditunda'), findsOneWidget);
    expect(pc.calls, isEmpty);
    await show({'status': 'qa', 'tester': 't1'});
    expect(pc.calls.single, 'pipeline_qa_media');
    expect(pc.requests.single, {
      'root': 'D:/Toko',
      'name': 'cart',
      'card': 'ISS-001',
      'kind': 'screen',
      'tester': 't1',
      'offset': 0,
    });
    const finished = {
      'status': 'selesai',
      'tester': '',
      'recordings': [path],
    };
    await show(finished);
    await tester.pump(const Duration(seconds: 3));
    expect(pc.calls.length, 1);
    expect(find.text('Putar rekaman'), findsOneWidget);
    await tester.widget<QaMedia>(find.byType(QaMedia)).fetch(123);
    expect(pc.requests.last, {
      'root': 'D:/Toko',
      'name': 'cart',
      'card': 'ISS-001',
      'kind': 'video',
      'recording': path,
      'offset': 123,
    });
    await show(finished, legacy: true);
    expect(find.byType(QaMedia), findsNothing);
    expect(find.textContaining('Perbarui Jarwo'), findsOneWidget);
  });
  testWidgets(
    'Only current chat findings enter the draft and media is on demand',
    (tester) async {
      final pc = _Pc();
      final feed = QaFeed(pc, 'p', () {});
      addTearDown(pc.close);
      addTearDown(feed.dispose);
      await tester.pump();
      var draft = '';
      final card = feed.card(
        feed.items([]).single,
        'D:/Toko',
        (s) => draft = s,
      );
      await tester.pumpWidget(testApp(home: Scaffold(body: card)));
      await tester.pump();
      await tester.tap(find.text('Lihat hasil'));
      await tester.pumpAndSettle();
      expect(find.text('Putar dari 02:18'), findsOneWidget);
      expect(draft, isEmpty);
      final send = find.text('Kirim temuan ke chat');
      await tester.scrollUntilVisible(send, 220);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(draft, contains('HEMAT10'));
      expect(draft, contains('Aktual · 150'));
      expect(pc.calls, ['qa_runs']);
    },
  );
  test('Wrapped MCP output and missing markers create one card per run', () {
    final marker = ChatItem(ChatKind.tool, 'exec', result: 'result [qa:a]');
    final other = ChatItem(ChatKind.tool, 'wait', result: '[qa:unknown]');
    final rows = qaItems([marker, marker, other], {'a': {}, 'b': {}});
    expect(rows.map((r) => r.result), ['[qa:a]', '[qa:unknown]', '[qa:b]']);
    expect(rows[1], same(other));
  });
  test('an old run does not stick to the end of the chat', () {
    final said = ChatItem(ChatKind.user, 'halo');
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = qaItems(
      [said],
      {
        'old': {'ended': now - 3600000},
        'new': {'ended': now - 60000},
      },
    );
    expect(rows.map((r) => r.result), ['', '[qa:new]']);
  });
  test('recording uses byte offsets and rejects missing data', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final file = File.fromUri(dir.uri.resolve('test.mp4'));
    await downloadRecording(
      file,
      (offset) async => {'size': 3, 'data': offset == 0 ? 'AQI=' : 'Aw=='},
      () => false,
    );
    expect(await file.readAsBytes(), [1, 2, 3]);
    await expectLater(
      downloadRecording(
        file,
        (_) async => {'size': 3, 'data': ''},
        () => false,
      ),
      throwsFormatException,
    );
    for (final bad in [
      {'kind': 'screen'},
      {'offset': 1},
      {'size': 0},
    ]) {
      await expectLater(
        downloadRecording(
          file,
          (_) async => {'size': 1, 'data': 'Bw==', ...bad},
          () => false,
        ),
        throwsFormatException,
      );
    }
    expect(qaTime(138000), '02:18');
  });
  testWidgets(
    'blocked and running states are localized and open on a narrow phone',
    (tester) async {
      var opened = false;
      for (final live in [true, false]) {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [InterfaceLanguage.delegate],
            home: Scaffold(
              body: SizedBox(
                width: 310,
                child: QaCard(
                  run: {
                    'title': 'Voucher checkout',
                    'status': live ? 'running' : 'blocked',
                    'ended': live ? 0 : 5000,
                    'cases': [
                      {'label': 'HEMAT10', 'status': 'pending'},
                    ],
                  },
                  open: (_) => opened = true,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text(live ? 'Running' : 'Blocked'), findsOneWidget);
        await tester.tap(find.text(live ? 'Monitor test' : 'View results'));
        expect(opened, isTrue);
        opened = false;
      }
    },
  );
  testWidgets('screen preview stops polling when closed', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QaMedia(
            live: true,
            times: const [138000],
            fetch: (_) async {
              count++;
              return {'data': ''};
            },
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Putar dari 02:18'), findsNothing);
    expect(find.text('Menunggu layar penguji…'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
    expect(count, 1);
  });
}
