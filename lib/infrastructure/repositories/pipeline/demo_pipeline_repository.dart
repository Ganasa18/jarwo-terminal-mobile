import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_opened.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/ui_manifest.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';

/// Sample Pipeline for trying the screens before the PC supports them
/// (`--dart-define=JARWO_PIPELINE_DEMO=true`). The app labels it as demo
/// data; it follows the PC's rules closely enough to walk every step.
class DemoPipelineRepository implements PipelineRepository {
  DemoPipelineRepository({int Function()? clock})
    : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch) {
    _seed();
  }

  final int Function() _clock;
  final _events = StreamController<Json>.broadcast();
  final Map<String, Json> _blueprints = {};
  final Map<String, ActionOutcome> _done = {};
  int _revision = 1, _questionId = 40;

  @override
  bool get demo => true;

  @override
  Stream<Json> get events => _events.stream;

  int get _now => _clock();

  Json _review(
    String status, {
    String mode = '',
    List<Json> votes = const [],
    int round = 0,
    List<String> reviewers = const [],
  }) => {
    'mode': mode,
    'reviewers': reviewers,
    'round': round,
    'votes': votes,
    'status': status,
    'target': '',
    'platform': 'mobile',
    'revision_sent_to': '',
    'revision_sent_at': 0,
    'history': <Json>[],
  };

  Json _vote(
    String reviewer,
    String agent,
    String verdict,
    String notes, [
    List<String> findings = const [],
  ]) => {
    'reviewer': reviewer,
    'agent': agent,
    'verdict': verdict,
    'notes': notes,
    'findings': findings,
    'at': _now - 4 * 60000,
  };

  Json _card(
    String id,
    String title,
    String status, {
    String priority = 'P2',
    List<String> deps = const [],
    String session = '',
    List<String> notes = const [],
  }) => {
    'id': id,
    'title': title,
    'body': 'Contoh tugas demo untuk $title.',
    'criteria': ['Perilaku sesuai PRD', 'Tes yang relevan lulus'],
    'priority': priority,
    'deps': deps,
    'labels': <String>[],
    'estimate': '2 j',
    'status': status,
    'session': session,
    'notes': notes,
    'updated': _now - 12 * 60000,
  };

  Json _spec(String name, String stage, {Json? question, int answers = 9}) => {
    'state': {
      'name': name,
      'platform': 'mobile',
      'description': 'Blueprint demo $name.',
      'stage': stage,
      'features': <String>[],
      'answers': [
        for (var i = 1; i <= answers; i++)
          {
            'question': 'Pertanyaan demo $i',
            'answer': 'Jawaban $i',
            'at': _now - i * 60000,
          },
      ],
      'session': 'demo-writer',
    },
    'files': stage == 'selesai'
        ? [
            for (final f in [
              'PRD.md',
              'USER_FLOW.md',
              'DECISIONS.md',
              'REQUIREMENTS.md',
            ])
              {'file': f, 'bytes': 4200, 'modified_ms': _now - 18 * 60000},
          ]
        : <Json>[],
    'question': question,
  };

  Json _question(String name, int number) => {
    'id': ++_questionId,
    'root': 'demo',
    'blueprint': name,
    'name': name,
    'session': 'demo-writer',
    'question': 'Metode pembayaran apa yang harus didukung di rilis pertama?',
    'topic': 'Pembayaran',
    'options': [
      {
        'teks': 'Transfer bank dan QRIS',
        'keterangan': 'Paling umum untuk UMKM',
        'disarankan': true,
      },
      {'teks': 'Kartu kredit saja', 'keterangan': ''},
      {
        'teks': 'Semua: transfer, QRIS, kartu, e-wallet',
        'keterangan': 'Butuh lebih banyak integrasi',
      },
    ],
    'number': number,
    'total': 9,
    'at': _now - 4 * 60000,
  };

  void _seed() {
    final approved = _review(
      'disetujui',
      mode: 'manusia',
      round: 2,
      votes: [_vote(owner, '', 'setuju', '')],
    );
    _blueprints['mobile-pipeline'] = {
      'spec': _spec('mobile-pipeline', 'selesai'),
      'pipeline': {
        'name': 'mobile-pipeline',
        'prd': approved,
        'alur': _review(
          'disetujui',
          mode: 'ai',
          round: 1,
          reviewers: ['r1', 'r2'],
          votes: [
            _vote('r1', 'codex', 'setuju', 'Alur lengkap.'),
            _vote('r2', 'claude', 'setuju', 'Tidak ada langkah buntu.'),
          ],
        ),
        'ui': _review(
          'seri',
          mode: 'ai',
          round: 1,
          reviewers: ['r3', 'r4'],
          votes: [
            _vote(
              'r3',
              'codex',
              'setuju',
              'Alur pantau sudah lengkap, layar konsisten dengan app.',
            ),
            _vote(
              'r4',
              'claude',
              'revisi',
              'Belum ada keadaan koneksi PC terputus.',
              [
                'Tambahkan layar saat koneksi PC terputus',
                'Tampilkan hasil belum diketahui setelah timeout',
              ],
            ),
          ],
        ),
        'cards': <Json>[],
        'orch': {
          'running': false,
          'agent': '',
          'parallel': 2,
          'log': <String>[],
        },
        'settings': {
          'reviewers': {
            'prd': ['codex', 'claude'],
            'alur': ['codex', 'claude'],
            'ui': ['claude', 'codex'],
          },
          'generator': 'codex',
          'worker': 'claude',
          'parallel': 3,
        },
      },
    };
    _blueprints['billing-v2'] = {
      'spec': _spec('billing-v2', 'selesai'),
      'pipeline': {
        'name': 'billing-v2',
        'prd': approved,
        'alur': approved,
        'ui': approved,
        'cards': [
          for (var i = 1; i <= 12; i++)
            _card(
              'BIL-${i.toString().padLeft(2, '0')}',
              'Tugas selesai $i',
              'selesai',
            ),
          _card(
            'BIL-14',
            'Webhook retry dengan backoff',
            'dikerjakan',
            priority: 'P1',
            session: 'demo-w1',
          ),
          _card(
            'BIL-15',
            'Ekspor laporan pajak bulanan',
            'dikerjakan',
            session: 'demo-w2',
          ),
          _card('BIL-13', 'Validasi nomor NPWP di form tagihan', 'review'),
          {
            ..._card(
              'BIL-16',
              'Keyboard tidak menutupi kolom bayar',
              'qa',
              session: 'demo-w3',
              notes: [
                'Lingkungan Android siap.',
                'QA: tombol Bayar tertutup keyboard di layar 360 × 800.',
              ],
            ),
            'tester': 'demo-qa',
            'qa_fails': 1,
            'qa_why': 'Perubahan tata letak form perlu dicek di VM.',
          },
          _card(
            'BIL-17',
            'Rekonsiliasi invoice ganda',
            'terblokir',
            priority: 'P1',
            deps: ['BIL-14'],
            notes: ['Butuh tabel retry dari BIL-14.'],
          ),
          _card(
            'BIL-18',
            'Notifikasi kartu kedaluwarsa',
            'backlog',
            priority: 'P1',
          ),
          _card(
            'BIL-19',
            'Halaman riwayat pembayaran',
            'backlog',
            deps: ['BIL-15'],
          ),
          _card('BIL-20', 'Ekspor tagihan ke CSV', 'backlog', priority: 'P3'),
          _card('BIL-21', 'Pengingat jatuh tempo', 'backlog'),
        ],
        'orch': {
          'running': true,
          'agent': 'codex',
          'parallel': 3,
          'log': [
            '09:20 Orchestrator mulai: 3 paralel, agen codex',
            '09:29 BIL-12 → selesai',
          ],
        },
        'settings': {
          'reviewers': {
            'prd': ['codex', 'claude'],
          },
          'generator': 'codex',
          'worker': 'codex',
          'parallel': 3,
        },
      },
    };
    _blueprints['onboarding-flow'] = {
      'spec': _spec('onboarding-flow', 'selesai'),
      'pipeline': {
        'name': 'onboarding-flow',
        'prd': approved,
        'alur': _review(
          'berjalan',
          mode: 'ai',
          round: 1,
          reviewers: ['r5', 'r6'],
          votes: [
            _vote('r5', 'codex', 'setuju', 'Semua fitur PRD punya alur.'),
          ],
        ),
        'ui': _review(''),
        'cards': <Json>[],
        'orch': {
          'running': false,
          'agent': '',
          'parallel': 1,
          'log': <String>[],
        },
        'settings': <String, dynamic>{},
      },
    };
    _blueprints['billing-v3'] = {
      'spec': _spec(
        'billing-v3',
        'interview',
        question: _question('billing-v3', 4),
        answers: 3,
      ),
      'pipeline': {
        'name': 'billing-v3',
        'prd': _review(''),
        'alur': _review(''),
        'ui': _review(''),
        'cards': <Json>[],
        'orch': {
          'running': false,
          'agent': '',
          'parallel': 1,
          'log': <String>[],
        },
        'settings': <String, dynamic>{},
      },
    };
  }

  Json _p(String name) {
    final b = _blueprints[name];
    if (b == null) throw StateError('blueprint "$name" belum ada');
    return b['pipeline'] as Json;
  }

  String _gate(String name, String stage) {
    final b = _blueprints[name]!;
    final p = b['pipeline'] as Json;
    String status(String s) => text(p[s] as Json, 'status');
    final spec = b['spec'] as Json;
    final written = text(spec['state'] as Json, 'stage') == 'selesai';
    if (!written) return 'PRD.md belum ditulis: interview belum selesai.';
    if (stage == 'prd') return '';
    if (status('prd') != 'disetujui') return 'Review PRD belum disetujui.';
    if (stage == 'alur') return '';
    if (status('alur') != 'disetujui') return 'Review alur belum disetujui.';
    if (stage == 'ui') return '';
    if (!['disetujui', 'dilewati'].contains(status('ui'))) {
      return 'Review UI belum disetujui atau dilewati.';
    }
    return '';
  }

  Json _opened(String name) {
    final p = _p(name);
    final cards = objects(p['cards']).map(PipelineCard.fromJson).toList();
    final done = {
      for (final c in cards)
        if (c.status == 'selesai') c.id,
    };
    return {
      'revision': _revision,
      'pipeline': p,
      'gates': {
        for (final s in ['prd', 'alur', 'ui', 'issues']) s: _gate(name, s),
      },
      'ready': [
        for (final c in cards)
          if (c.status == 'backlog' && c.deps.every(done.contains)) c.id,
      ],
      'diagrams': [
        'spec $name - A1 Daftar akun',
        'spec $name - A2 Verifikasi usaha',
      ],
      'design': 'Pipeline Mobile',
      'platform': 'mobile',
      'designs': ['Pipeline Mobile', 'Billing'],
      'design_ready': true,
      'flows': [
        {'code': 'A1', 'name': 'Pantau blueprint', 'steps': 5},
        {'code': 'A2', 'name': 'Beri keputusan review', 'steps': 7},
        {'code': 'A3', 'name': 'Kendalikan tugas', 'steps': 4},
      ],
      'issue_running': text(p, 'issue_session').isNotEmpty && cards.isEmpty,
      'spec': _blueprints[name]!['spec'],
    };
  }

  /// Every task as the PC lists it, with its story.
  List<Json> _board(List<Json> cards) {
    bool open(Json c) => c['status'] != 'selesai';
    List<String> deps(Json c) => strings(c['deps']);
    return [
      for (final c in cards)
        {
          ...c,
          'after': [
            for (final d in cards)
              if (open(d) && deps(c).contains(d['id'])) d['title'],
          ],
          'unlocks': [
            for (final x in cards)
              if (open(x) && deps(x).contains(c['id'])) x['title'],
          ],
          'steps': c['steps'] ?? _story(c),
        },
    ];
  }

  List<Json> _story(Json c) {
    Json step(String who, String what, int minutes, [String text = '']) => {
      'who': who,
      'what': what,
      'text': text,
      'at': number(c, 'updated') - minutes * 60000,
    };
    return switch (c['status']) {
      'review' => [
        step('worker', 'done', 54),
        step('reviewer', 'changes', 33, 'Nomor 15 digit masih ditolak.'),
        step('worker', 'done', 12),
        step('reviewer', 'agreed', 0),
      ],
      'qa' ||
      'selesai' => [step('worker', 'done', 30), step('reviewer', 'agreed', 0)],
      'terblokir' => [
        step('worker', 'blocked', 0, strings(c['notes']).lastOrNull ?? ''),
      ],
      _ => <Json>[],
    };
  }

  @override
  Future<PipelineList> list(String root) async {
    final rows = <BlueprintSummary>[];
    final questions = <InterviewQuestion>[];
    for (final entry in _blueprints.entries) {
      final p = entry.value['pipeline'] as Json;
      final spec = entry.value['spec'] as Json;
      final cards = objects(p['cards']).map(PipelineCard.fromJson).toList();
      final ui = p['ui'] as Json;
      final question = spec['question'];
      if (question is Json) questions.add(InterviewQuestion.fromJson(question));
      rows.add(
        BlueprintSummary.fromJson({
          'name': entry.key,
          'stage': text(spec['state'] as Json, 'stage'),
          'platform': 'mobile',
          'docs': (spec['files'] as List).length,
          'updated_ms': _now - rows.length * 600000,
          'question': question is Json,
          'pipeline': {
            for (final s in reviewStages) s: text(p[s] as Json, 'status'),
            'cards': _board(objects(p['cards'])),
            'cards_total': cards.length,
            'cards_done': cards.where((c) => c.status == 'selesai').length,
            'cards_blocked': cards.where((c) => c.status == 'terblokir').length,
            'cards_active': cards.where((c) => c.status == 'dikerjakan').length,
            'votes_in': PipelineReview.fromJson(
              p['alur'] as Json,
            ).aiVotes.length,
            'reviewers': (ui['reviewers'] as List).length,
            'orchestrator_running': (p['orch'] as Json)['running'] == true,
            'issue_running': false,
          },
        }),
      );
    }
    return PipelineList(rows, questions);
  }

  @override
  Future<PipelineOpened> open(String root, String name) async =>
      PipelineOpened.fromJson(_opened(name));

  @override
  Future<String> document(String root, String name, String file) async =>
      '# $file\n\nDokumen demo untuk **$name**. Di PC, isi ini datang dari '
      '`docs/spec/$name/$file`.\n\n## Tujuan\n\n- Pemilik memantau dan '
      'memutuskan dari HP.\n- Agen tetap berjalan di PC.\n';

  @override
  Future<UiManifest> uiManifest(String root, String name) async =>
      UiManifest.fromJson({
        'design': 'Pipeline Mobile',
        'version': '09:12',
        'screens': [
          for (final (n, f) in [
            ('Beranda', 'A1'),
            ('Pipeline', 'A1'),
            ('Ringkasan', 'A2'),
            ('Tugas', 'A3'),
          ])
            {
              'name': n,
              'path': '',
              'width': 390,
              'height': 844,
              'flows': [f],
            },
        ],
      });

  @override
  Future<Uint8List?> image(String path) async => null;

  @override
  Future<FlowDiagram> diagram(String root, String name, String diagram) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    Json box(
      String id,
      double x,
      double y,
      String t, [
      String shape = 'rect',
    ]) => {
      'id': id,
      'x': x,
      'y': y,
      'w': 160,
      'h': 56,
      'shape': shape,
      'text': t,
    };
    return FlowDiagram.fromJson({
      'nodes': [
        box('A', 120, 0, 'Buka aplikasi', 'stadium'),
        box('B', 120, 110, 'Isi data akun'),
        {...box('C', 120, 220, 'Data valid?', 'diamond'), 'h': 80},
        box('D', 0, 360, 'Simpan akun'),
        box('E', 240, 360, 'Tampilkan galat'),
      ],
      'edges': [
        {'from': 'A', 'to': 'B', 'end': 'arrow'},
        {'from': 'B', 'to': 'C', 'end': 'arrow'},
        {'from': 'C', 'to': 'D', 'end': 'arrow', 'label': 'ya'},
        {'from': 'C', 'to': 'E', 'end': 'arrow', 'label': 'tidak'},
        {'from': 'E', 'to': 'B', 'end': 'arrow'},
      ],
    });
  }

  @override
  Future<void> subscribe(String root, String name) async {}

  @override
  Future<void> unsubscribe(String root, String name) async {}

  @override
  Future<ActionOutcome> status(String operationId) async =>
      _done[operationId] ?? const ActionOutcome(OutcomeKind.unknown);

  @override
  Future<ActionOutcome> act(PipelineAction action, String operationId) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final a = action.params;
    final name = text(a, 'name');
    if (action.type == 'pipeline_archive') {
      final p = _blueprints[name]?['pipeline'] as Json?;
      if (p == null) {
        return const ActionOutcome(
          OutcomeKind.failed,
          message: 'Blueprint tidak ditemukan.',
        );
      }
      final orch = p['orch'] as Json? ?? const {};
      if (orch['running'] == true ||
          (p['cards'] as List? ?? const []).whereType<Json>().any(
            (c) => c['status'] == 'dikerjakan',
          )) {
        return const ActionOutcome(
          OutcomeKind.failed,
          message:
              'Selesaikan review dan tugas Pipeline yang masih berjalan sebelum menghapus blueprint.',
        );
      }
      _blueprints.remove(name);
      const outcome = ActionOutcome(OutcomeKind.done);
      _done[operationId] = outcome;
      _events.add({'type': 'pipeline_changed', 'root': 'demo', 'name': name});
      return outcome;
    }
    try {
      _apply(action.type, name, a);
    } on StateError catch (e) {
      return ActionOutcome(OutcomeKind.failed, message: e.message);
    }
    _revision++;
    final target = action.type == 'spec_create' ? text(a, 'name') : name;
    final outcome = ActionOutcome(
      OutcomeKind.done,
      opened: PipelineOpened.fromJson(_opened(target)),
    );
    _done[operationId] = outcome;
    _events.add({
      'type': 'pipeline_changed',
      'root': 'demo',
      'name': target,
      'revision': _revision,
    });
    return outcome;
  }

  void _apply(String type, String name, Json a) {
    if (type == 'spec_create') {
      if (_blueprints.containsKey(name)) {
        throw StateError('blueprint "$name" sudah ada');
      }
      _blueprints[name] = {
        'spec': _spec(
          name,
          'interview',
          question: _question(name, 1),
          answers: 0,
        ),
        'pipeline': {
          'name': name,
          'prd': _review(''),
          'alur': _review(''),
          'ui': _review(''),
          'cards': <Json>[],
          'orch': {
            'running': false,
            'agent': '',
            'parallel': 1,
            'log': <String>[],
          },
          'settings': <String, dynamic>{},
        },
      };
      return;
    }
    final p = _p(name);
    final stage = text(a, 'stage');
    Json review() => p[stage] as Json;
    void open(String s) {
      final gate = _gate(name, s);
      if (gate.isNotEmpty) throw StateError(gate);
    }

    switch (type) {
      case 'spec_answer':
        final spec = _blueprints[name]!['spec'] as Json;
        final state = spec['state'] as Json;
        final q = spec['question'] as Json?;
        if (q == null || number(q, 'id') != number(a, 'id')) {
          throw StateError('pertanyaan ini sudah tidak menunggu');
        }
        (state['answers'] as List).add({
          'question': text(q, 'question'),
          'answer': text(a, 'answer'),
          'at': _now,
        });
        final next = number(q, 'number') + 1;
        if (next > 9) {
          state['stage'] = 'selesai';
          spec['question'] = null;
          _blueprints[name]!['spec'] = _spec(name, 'selesai');
        } else {
          spec['question'] = _question(name, next);
        }
      case 'pipeline_review_decide':
        open(stage);
        final r = review();
        r['mode'] = text(r, 'mode').isEmpty ? 'manusia' : r['mode'];
        r['round'] = number(r, 'round') < 1 ? 1 : r['round'];
        (r['votes'] as List).add(
          _vote(owner, '', text(a, 'verdict'), text(a, 'notes')),
        );
        r['status'] = switch (text(a, 'verdict')) {
          'setuju' => 'disetujui',
          'tolak' => 'ditolak',
          _ => 'revisi',
        };
        r['revision_sent_to'] = '';
      case 'pipeline_review_start':
        open(stage);
        final r = review();
        if (text(r, 'status') == 'berjalan') {
          throw StateError(
            'Review masih berjalan. Beri keputusan sebagai pemilik sebelum memulai putaran baru.',
          );
        }
        final agents = strings(a['agents']);
        final ai = text(a, 'mode') == 'ai';
        if (ai && (agents.length < 2 || agents.length > 5)) {
          throw StateError('Voting AI butuh 2–5 reviewer.');
        }
        r['round'] = number(r, 'round') + 1;
        r['mode'] = ai ? 'ai' : 'manusia';
        r['reviewers'] = [for (var i = 0; i < agents.length; i++) 'demo-r$i'];
        r['votes'] = <Json>[];
        r['status'] = 'berjalan';
      case 'pipeline_review_skip':
        open('ui');
        (p['ui'] as Json)['status'] = 'dilewati';
      case 'pipeline_revise':
        open(stage);
        final r = PipelineReview.fromJson(review());
        if (text(a, 'notes').trim().isEmpty && !r.hasRevisionNotes) {
          throw StateError(
            'Tuliskan catatan revisi atau gunakan temuan reviewer sebelum mengirim ke agen.',
          );
        }
        review()['status'] = 'revisi';
        review()['revision_sent_to'] = text(a, 'session');
        review()['revision_sent_at'] = _now;
      case 'pipeline_ui_link' || 'pipeline_design_ui':
        open('ui');
        (p['ui'] as Json)['target'] = text(a, 'target');
        (p['ui'] as Json)['status'] = 'revisi';
      case 'pipeline_issues_start':
        open('issues');
        if ((p['cards'] as List).isNotEmpty) {
          throw StateError('Blueprint sudah memiliki tugas di Kanban.');
        }
        p['cards'] = [
          _card('ISS-001', 'Model dan penyimpanan', 'backlog', priority: 'P0'),
          _card(
            'ISS-002',
            'Layar daftar',
            'backlog',
            priority: 'P1',
            deps: ['ISS-001'],
          ),
          _card('ISS-003', 'Layar detail', 'backlog', deps: ['ISS-002']),
        ];
      case 'pipeline_card_add':
        final issue = a['issue'] as Json;
        final cards = p['cards'] as List;
        if (cards.length >= maxCards) {
          throw StateError('Maksimal $maxCards tugas per blueprint.');
        }
        cards.add(
          _card(
            'ISS-${(cards.length + 1).toString().padLeft(3, '0')}',
            text(issue, 'judul'),
            'backlog',
            priority: text(issue, 'prioritas', 'P2'),
            deps: strings(issue['tergantung']),
          ),
        );
      case 'pipeline_card_move':
        final snapshot = PipelineSnapshot.fromJson(_opened(name));
        final card = snapshot.card(text(a, 'id'));
        if (card == null) throw StateError('kartu tidak ditemukan');
        final block = snapshot.moveBlock(card, text(a, 'status'));
        if (block != null) throw StateError(block);
        for (final c in (p['cards'] as List).whereType<Json>()) {
          if (c['id'] == card.id) {
            c['steps'] = [
              ..._story(c),
              {
                'who': 'owner',
                'what': c['status'] == 'review' ? 'approved' : 'moved',
                'text': text(a, 'status'),
                'at': _now,
              },
            ];
            c['updated'] = _now;
            c['status'] = text(a, 'status');
            if (c['status'] == 'backlog') c['session'] = '';
          }
        }
      case 'pipeline_card_revise':
        for (final c in objects(p['cards'])) {
          if (c['id'] != a['id']) continue;
          c['steps'] = [
            ..._story(c),
            {
              'who': 'owner',
              'what': 'changes',
              'text': text(a, 'notes'),
              'at': _now,
            },
          ];
          c['updated'] = _now;
          c['status'] = 'dikerjakan';
        }
      case 'pipeline_orchestrate':
        final orch = p['orch'] as Json;
        if (a['run'] == true) {
          open('issues');
          if ((p['cards'] as List).isEmpty) {
            throw StateError('Belum ada issue di Kanban.');
          }
          orch['agent'] = text(a, 'agent');
          orch['parallel'] = number(a, 'parallel').clamp(1, maxParallel);
        }
        orch['running'] = a['run'] == true;
      case 'pipeline_cards_clear':
        final orch = p['orch'] as Json;
        final cards = p['cards'] as List;
        if (orch['running'] == true ||
            cards.whereType<Json>().any((c) => c['status'] == 'dikerjakan')) {
          throw StateError(
            'Hentikan orchestrator dan tunggu issue yang dikerjakan selesai dulu.',
          );
        }
        cards.clear();
      case 'pipeline_settings_save':
        final settings = AgentSettings.fromJson(a['settings'] as Json);
        if (settings.problem != null) throw StateError(settings.problem!);
        p['settings'] = jsonDecode(jsonEncode(settings.toJson()));
      default:
        throw StateError('Tindakan tidak dikenal: $type');
    }
  }
}
