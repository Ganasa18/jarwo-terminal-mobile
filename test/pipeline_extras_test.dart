import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/core/services/alert/pipeline_alerts.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/flow_diagram_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_view.dart';

BlueprintSummary _blueprint(String name, {String prd = '', bool q = false}) =>
    BlueprintSummary.fromJson({
      'name': name,
      'question': q,
      'pipeline': {'prd': prd},
    });

InterviewQuestion _question(int id, String blueprint, String text) =>
    InterviewQuestion.fromJson({
      'id': id,
      'blueprint': blueprint,
      'question': text,
    });

void main() {
  group('Pipeline notifications', () {
    test('the first list is quiet, then each new wait notifies once', () {
      final alerts = PipelineAlerts();
      final first = alerts.update([_blueprint('Toko Online')], const []);
      expect(first.fresh, isEmpty);

      // The PC names the question's blueprint by its folder slug.
      final asked = alerts.update(
        [_blueprint('Toko Online', q: true)],
        [_question(1, 'toko-online', 'Pembayaran apa saja?')],
      );
      expect(asked.fresh, hasLength(1));
      expect(asked.fresh.single.blueprint, 'Toko Online');
      expect(asked.fresh.single.text, 'Pembayaran apa saja?');
      expect(asked.fresh.single.tag, 'pipeline:Toko Online');

      final again = alerts.update(
        [_blueprint('Toko Online', q: true)],
        [_question(1, 'toko-online', 'Pembayaran apa saja?')],
      );
      expect(again.fresh, isEmpty);

      final tie = alerts.update([
        _blueprint('Toko Online', prd: 'seri'),
      ], const []);
      expect(tie.fresh.single.title, contains('PRD'));
      expect(tie.resolved, isEmpty);

      final settled = alerts.update([
        _blueprint('Toko Online', prd: 'disetujui'),
      ], const []);
      expect(settled.fresh, isEmpty);
      expect(settled.resolved, ['Toko Online']);
    });

    test('a notification tag opens its blueprint, a session tag does not', () {
      expect(pipelineBlueprintOf('pipeline:Toko Online'), 'Toko Online');
      expect(pipelineBlueprintOf('pipeline:'), isNull);
      expect(pipelineBlueprintOf('a1b2c3'), isNull);
      expect(blueprintSlug('  Toko   Online '), 'toko-online');
    });
  });

  group('Flow diagrams', () {
    test('a diagram from the PC keeps its shapes, lines and table rows', () {
      final d = FlowDiagram.fromJson({
        'nodes': [
          {
            'id': 'A',
            'x': 0,
            'y': 0,
            'w': 140,
            'h': 56,
            'shape': 'round',
            'text': 'Mulai',
          },
          {
            'id': 'B',
            'x': 0,
            'y': 120,
            'w': 140,
            'h': 80,
            'shape': 'diamond',
            'text': 'Valid?',
            'stroke': '#7fb7e0',
          },
          {
            'id': 'T',
            'x': 300,
            'y': 0,
            'w': 210,
            'h': 80,
            'shape': 'table',
            'text': 'users',
            'rows': [
              {'id': 'r1', 'name': 'id', 'type': 'int'},
              {'id': 'r2', 'name': 'email'},
              {'id': 'r3', 'name': 'nama'},
            ],
          },
        ],
        'edges': [
          {'from': 'A', 'to': 'B', 'end': 'arrow', 'label': 'lanjut'},
        ],
      });
      expect(d.node('A')!.kind, 'stadium');
      expect(d.node('B')!.stroke, const Color(0xFF7FB7E0));
      expect(d.node('T')!.rows, ['id · int', 'email', 'nama']);
      expect(d.node('T')!.bounds.height, 32 + 3 * 24);
      expect(d.edges.single.label, 'lanjut');
      expect(d.bounds.left, -24);
      expect(flowDiagramLabel('Toko', 'spec Toko - A1 Bayar'), 'A1 Bayar');
    });

    test('lines go down, sideways, or around for a step back', () {
      const a = Rect.fromLTWH(0, 0, 100, 50);
      final down = FlowDiagramPainter.route(
        a,
        const Rect.fromLTWH(0, 100, 100, 50),
      );
      expect(down.first, a.bottomCenter);
      expect(down.last, const Offset(50, 100));
      final side = FlowDiagramPainter.route(
        a,
        const Rect.fromLTWH(200, 0, 100, 50),
      );
      expect(side.first, a.centerRight);
      final back = FlowDiagramPainter.route(
        const Rect.fromLTWH(0, 200, 100, 50),
        a,
      );
      expect(back[1].dx, greaterThan(100));
      expect(back.last, a.centerRight);
    });
  });

  test('running sessions keep their order while output arrives', () {
    TerminalSession s(String id, int started, int last) =>
        TerminalSession.fromJson({
          'id': id,
          'started_ms': started,
          'last_ms': last,
          'alive': true,
        });
    final before = [s('a', 1, 50), s('b', 2, 10)]..sort(bySessionStart);
    final after = [s('a', 1, 10), s('b', 2, 99)]..sort(bySessionStart);
    expect(before.map((x) => x.id), ['b', 'a']);
    expect(after.map((x) => x.id), ['b', 'a']);
  });

  testWidgets('the full-screen picture swipes to the next one', (tester) async {
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    final images = ChatImages((_) async => png);
    final items = transcriptItems({
      'items': [
        {
          'k': 'user',
          'text': '',
          'pics': [r'C:\p\satu.png'],
        },
        {'k': 'agent', 'text': 'lihat'},
        {
          'k': 'user',
          'text': '',
          'pics': [r'C:\p\dua.png'],
        },
      ],
    });
    expect(chatPictures(items, ''), [r'C:\p\satu.png', r'C:\p\dua.png']);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            items: items,
            images: images,
            busy: false,
            status: '',
            elapsed: '',
            empty: '',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Image).last);
    await tester.pumpAndSettle();
    expect(find.text('satu.png'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('dua.png'), findsOneWidget);
    expect(find.text('2 / 2'), findsOneWidget);
  });
}
