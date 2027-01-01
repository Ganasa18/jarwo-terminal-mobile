import 'dart:async';

import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_opened.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';

/// Where the package "Pembayaran" of the sample shop stands.
enum Stand { first, revised, review, stopped }

/// A PC with one blueprint: a package of four issues, tasks on their own, and
/// the roads of `pipeline_road_v1`.
class RoadApi extends DemoPipelineRepository {
  RoadApi({this.stand = Stand.first, this.en = false});
  Stand stand;
  final bool en;
  bool running = true;
  final _changes = StreamController<Json>.broadcast();

  @override
  bool get demo => false;

  @override
  Stream<Json> get events => _changes.stream;

  /// The board of the PC moved on.
  void move(Stand to) {
    stand = to;
    _changes.add({'root': '/kasir', 'name': name});
  }

  static const name = 'Kasir Merchant';
  String t(String a, String b) => en ? b : a;
  int ago(int minutes) =>
      DateTime.now().millisecondsSinceEpoch - minutes * 60000;

  Json _step(String kind, String state, [Json more = const {}]) => {
    'kind': kind,
    'state': state,
    ...more,
  };

  late final _issues = [
    ('ISS-013', t('Pilih cara bayar', 'Pick a payment method')),
    ('ISS-014', t('Bayar dengan QRIS', 'Pay with QRIS')),
    ('ISS-015', t('Refund sebagian', 'Partial refund')),
    ('ISS-016', t('Struk dan email', 'Receipt and email')),
  ];

  List<Json> _first(int at) => [
    for (final (i, (id, title)) in _issues.indexed)
      _step('issue', i < at ? 'done' : (i == at ? 'now' : 'later'), {
        'id': id,
        'text': title,
        if (i < at) 'ms': (21 - i * 4) * 60000,
        if (i == at) 'since': ago(18),
      }),
    _step('report', at > 3 ? 'done' : 'later'),
  ];

  List<Json> _asked(String state, {bool owner = true}) => [
    if (!owner)
      _step('ask', state, {
        'by': 'reviewer',
        'text': t('Tolak pembayaran kurang', 'Refuse an underpayment'),
      }),
    if (owner)
      _step('ask', state, {
        'by': 'owner',
        'text': t('Kode QRIS berlaku 5 menit', 'QRIS codes last 5 minutes'),
        if (state == 'now') 'since': ago(4),
      }),
    _step('report', state == 'done' ? 'done' : 'later'),
  ];

  Json get _payment {
    final review = stand == Stand.review, stop = stand == Stand.stopped;
    final revised = stand != Stand.first;
    final here = review || stop ? 2 : 1;
    String at(int i) => i < here
        ? 'done'
        : i > here
        ? 'later'
        : stop
        ? 'stop'
        : 'now';
    return {
      'name': t('Pembayaran', 'Payment'),
      'lead': 'ISS-014',
      'cards': [for (final (id, _) in _issues) id],
      'round': revised ? 2 : 0,
      'after': <String>[],
      'stops': [
        {'key': 'queue', 'state': 'done'},
        {
          'key': 'work',
          'state': at(1),
          'steps': revised ? _asked(here == 1 ? 'now' : 'done') : _first(1),
        },
        {
          'key': 'review',
          'state': at(2),
          'steps': [
            _step(
              'tests',
              here < 2
                  ? 'later'
                  : stop
                  ? 'stop'
                  : 'done',
            ),
            _step('check', review ? 'now' : 'later', {
              'by': 'ai',
              'of': 3,
              if (review) 'since': ago(4),
            }),
            _step('pick', 'later'),
            _step('merge', 'later'),
          ],
        },
        {
          'key': 'qa',
          'state': 'later',
          'maybe': true,
          'steps': [_step('ready', 'later'), _step('try', 'later')],
        },
        {'key': 'done', 'state': 'later'},
      ],
      'before': [
        if (revised) ...[
          {'round': 0, 'met': 2, 'of': 5, 'steps': _first(4)},
          {
            'round': 1,
            'met': 4,
            'of': 5,
            'steps': _asked('done', owner: false),
          },
        ],
      ],
    };
  }

  Json _single(
    String id,
    String title,
    int at, {
    List<String> after = const [],
  }) {
    String state(int i) => i < at || at == 4
        ? 'done'
        : i > at
        ? 'later'
        : 'now';
    return {
      'name': title,
      'lead': id,
      'cards': [id],
      'round': 0,
      'after': after,
      'stops': [
        {'key': 'queue', 'state': state(0)},
        {
          'key': 'work',
          'state': state(1),
          'steps': [
            _step('issue', state(1), {'id': id, 'text': title}),
            _step('report', at > 1 ? 'done' : 'later'),
          ],
        },
        {
          'key': 'review',
          'state': state(2),
          'steps': [
            _step('tests', at > 1 ? 'done' : 'later'),
            _step('check', state(2), {'by': 'owner', 'of': 1}),
            _step('merge', at > 2 ? 'done' : 'later'),
          ],
        },
        {'key': 'done', 'state': state(4)},
      ],
      'before': <Json>[],
    };
  }

  late final _others = [
    ('ISS-010', t('Skema pesanan', 'Order schema'), 'selesai', 4),
    ('ISS-011', t('Simpan pesanan', 'Save an order'), 'selesai', 4),
    ('ISS-012', t('Riwayat pesanan', 'Order history'), 'selesai', 4),
    ('ISS-019', t('Daftar akun', 'Sign up'), 'review', 2),
    ('ISS-017', t('Kode promo', 'Promo codes'), 'backlog', 0),
    ('ISS-018', t('Warna tema toko', 'Shop theme colour'), 'backlog', 0),
  ];

  List<Json> get _cards => [
    for (final (i, (id, title)) in _issues.indexed)
      {
        'id': id,
        'title': title,
        'status': switch (stand) {
          Stand.first =>
            i == 0 ? 'review' : (i == 1 ? 'dikerjakan' : 'backlog'),
          Stand.revised => i == 1 ? 'dikerjakan' : 'review',
          Stand.review => 'review',
          Stand.stopped => i == 1 ? 'terblokir' : 'review',
        },
        if (i != 1) 'ai_waiting': true,
        if (i == 1) 'session': 'w1',
        if (i == 1 && stand == Stand.review) 'reviewer': 'r1',
        'updated': ago(4 + i),
        'criteria': <String>[],
        if (i == 1) ...{
          'body': t(
            'Pembeli memindai QRIS di layar bayar. Pesanan lunas begitu bank '
                'mengonfirmasi jumlah yang pas.',
            'The buyer scans QRIS on the payment screen. The order is paid '
                'once the bank confirms the exact amount.',
          ),
          'criteria': [
            t(
              'QRIS tampil kurang dari 2 detik.',
              'QRIS shows in under 2 seconds.',
            ),
            t('Kode QRIS berlaku 15 menit.', 'QRIS codes last 15 minutes.'),
          ],
          if (stand != Stand.first)
            'asked': [
              {
                'round': 1,
                'by': 'reviewer',
                'text': t(
                  'Pembayaran kurang tetap diterima.',
                  'An underpayment is still accepted.',
                ),
              },
              {
                'round': 2,
                'by': 'owner',
                'text': t(
                  'Kode QRIS berlaku 5 menit.',
                  'QRIS codes last 5 minutes.',
                ),
                'replaces': [1],
              },
            ],
          if (stand == Stand.stopped)
            'steps': [
              {
                'who': 'jarwo',
                'what': 'blocked',
                'at': ago(4),
                'text': t(
                  'Tes pembayaran QRIS gagal di ketiga versi: pesanan tetap '
                      'belum lunas setelah bank mengonfirmasi.',
                  'The QRIS payment test fails in all three versions: the '
                      'order stays unpaid after the bank confirms.',
                ),
              },
            ],
        },
      },
    for (final (id, title, status, _) in _others)
      {
        'id': id,
        'title': title,
        'status': status,
        'updated': ago(status == 'selesai' ? 300 : 30),
        if (status == 'review')
          'result': t(
            'Pelanggan bisa mendaftar dengan nomor HP.',
            'Customers can sign up with their phone number.',
          ),
      },
  ];

  @override
  Future<PipelineList> list(String root) async => PipelineList(
    [
      if (root.isEmpty || root == '/kasir')
        BlueprintSummary.fromJson({
          'name': name,
          'stage': 'selesai',
          'updated_ms': ago(4),
          'pipeline': {
            for (final s in reviewStages) s: 'disetujui',
            'cards': _cards,
            'roads': [
              _payment,
              for (final (id, title, _, at) in _others)
                _single(
                  id,
                  title,
                  at,
                  after: [if (id == 'ISS-017') t('Pembayaran', 'Payment')],
                ),
            ],
            'cards_total': _cards.length,
            'cards_done': 3,
            'cards_active': 1,
            'orchestrator_running': running,
          },
        }),
    ],
    const [],
    AgentSetup.fromJson({'mode': 'dark', 'workers': 2, 'reviewers': 2}),
  );

  @override
  Future<PipelineOpened> open(String root, String name) async =>
      PipelineOpened.fromJson({
        'revision': 1,
        'pipeline': {
          'name': name,
          for (final s in reviewStages) s: {'status': 'disetujui'},
          'cards': _cards,
          'orch': {'running': running},
        },
        'spec': {
          'state': {'name': name, 'stage': 'selesai'},
          'files': <Json>[],
        },
      });
}
